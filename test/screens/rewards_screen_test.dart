import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/reward_screen.dart';
import 'package:kodelima/screens/rewards_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixtures.dart';

const _ids = ['a/01-one', 'a/02-two', 'a/03-three'];

/// A store with a lesson finished on each of [count] days from [from].
Future<ProgressStore> _studied(DateTime from, int count, DateTime now) async {
  SharedPreferences.setMockInitialValues({});
  var clock = from;
  final store = await ProgressStore.load(now: () => clock);
  for (var i = 0; i < count; i++) {
    clock = DateTime(from.year, from.month, from.day + i, 12);
    await store.markDone(_ids.first);
  }
  clock = now;
  return store;
}

void main() {
  Future<void> open(
    WidgetTester tester,
    ProgressStore progress, {
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
  }) => pumpApp(
    tester,
    '/rewards',
    course: rewardCourse(),
    progress: progress,
    size: size,
    textScale: textScale,
    mode: mode,
  );

  testWidgets('without a streak it says how to start one', (tester) async {
    await open(tester, await testStore());
    expect(find.textContaining('Belum ada streak.'), findsOneWidget);
    expect(find.text('7 hari lagi, XP dobel 30 menit'), findsOneWidget);
    expect(find.text('30 hari lagi, XP dobel 1 jam'), findsOneWidget);
    expect(find.text('100 hari lagi, XP dobel 2 jam'), findsOneWidget);
    expect(find.text('Pelindung streak: 0 dari 2'), findsOneWidget);
  });

  testWidgets('the first sticker comes on day 7, not on day 6', (tester) async {
    final from = DateTime(2026, 1, 1);
    await open(tester, await _studied(from, 6, DateTime(2026, 1, 6, 13)));
    expect(find.text('6 hari berturut-turut'), findsOneWidget);
    expect(find.textContaining('1 hari lagi'), findsOneWidget);
    expect(find.text('Sudah didapat'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, await _studied(from, 7, DateTime(2026, 1, 7, 13)));
    expect(
      find.text('XP dobel 30 menit, berlaku sampai besok'),
      findsOneWidget,
    );
    expect(find.textContaining('23 hari lagi'), findsOneWidget);
    expect(find.text('Pelindung streak: 1 dari 2'), findsOneWidget);
  });

  testWidgets('a sticker stays after the streak breaks', (tester) async {
    await open(
      tester,
      await _studied(DateTime(2026, 1, 1), 8, DateTime(2026, 3, 1)),
    );
    expect(find.textContaining('Belum ada streak.'), findsOneWidget);
    expect(find.text('Sudah didapat'), findsOneWidget);
    expect(find.text('30 hari lagi, XP dobel 1 jam'), findsOneWidget);
  });

  testWidgets('100 days earn all three stickers, in dark mode too', (
    tester,
  ) async {
    final from = DateTime(2026, 1, 1);
    await open(
      tester,
      await _studied(from, 99, DateTime(2026, 4, 9, 13)),
      mode: ThemeMode.dark,
    );
    expect(find.text('Sudah didapat'), findsNWidgets(2));
    expect(find.textContaining('1 hari lagi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      await _studied(from, 100, DateTime(2026, 4, 10, 13)),
      mode: ThemeMode.dark,
    );
    expect(find.text('Sudah didapat'), findsNWidgets(2));
    expect(find.text('XP dobel 2 jam, berlaku 7 hari lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('double XP', () {
    late ProgressStore progress;
    var now = DateTime(2026);
    final startButton = find.widgetWithText(FilledButton, 'Mulai XP dobel');

    /// The sticker for a week was earned on 7 January.
    Future<void> openWeek(
      WidgetTester tester, {
      int days = 7,
      DateTime? at,
      Size size = const Size(390, 844),
      double textScale = 1,
    }) async {
      SharedPreferences.setMockInitialValues({});
      progress = await ProgressStore.load(now: () => now);
      for (var i = 1; i <= days; i++) {
        now = DateTime(2026, 1, i, 12);
        await progress.markDone(_ids.first);
      }
      now = at ?? DateTime(2026, 1, 8, 14);
      await open(tester, progress, size: size, textScale: textScale);
    }

    testWidgets('starts only after confirming, and shows when it ends', (
      tester,
    ) async {
      await openWeek(tester);
      expect(
        find.text('XP dobel 30 menit, berlaku sampai hari ini'),
        findsOneWidget,
      );
      await tester.tap(startButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('tidak bisa dijeda'), findsOneWidget);
      expect(find.textContaining('sudah kamu selesaikan'), findsNothing);
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();
      expect(progress.rewardAt('xp-week'), isNull);

      await tester.tap(startButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();
      expect(progress.rewardAt('xp-week'), now.toUtc());
      expect(find.text('XP dobel jalan sampai 14.30'), findsOneWidget);
      expect(startButton, findsNothing);

      // The row changes by itself when the time is up.
      now = DateTime(2026, 1, 8, 14, 30);
      await tester.pump(const Duration(minutes: 30));
      expect(find.text('Sudah didapat'), findsOneWidget);
    });

    testWidgets('is not started when it expired behind the question', (
      tester,
    ) async {
      await openWeek(tester, at: DateTime(2026, 1, 8, 23, 59));
      await tester.tap(startButton);
      await tester.pumpAndSettle();
      now = DateTime(2026, 1, 9);
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();
      expect(progress.rewardAt('xp-week'), isNull);
      expect(find.text('Sudah didapat'), findsOneWidget);
    });

    testWidgets('one at a time', (tester) async {
      await openWeek(tester, days: 30, at: DateTime(2026, 1, 30, 14));
      await progress.mergeRewards([(id: 'xp-week', at: now.toUtc())]);
      await tester.pumpAndSettle();
      expect(find.text('XP dobel jalan sampai 14.30'), findsOneWidget);
      expect(tester.widget<FilledButton>(startButton).onPressed, isNull);
    });

    testWidgets('two started on two phones leave no timer behind', (
      tester,
    ) async {
      await openWeek(tester, days: 30, at: DateTime(2026, 1, 30, 14));
      await progress.mergeRewards([
        (id: 'xp-week', at: now.toUtc()),
        (id: 'xp-month', at: now.toUtc()),
      ]);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(hours: 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('says so when no lesson is left to double', (tester) async {
      await openWeek(tester);
      for (final id in _ids) {
        await progress.markDone(id);
      }
      await tester.pumpAndSettle();
      await tester.tap(startButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('sudah kamu selesaikan'), findsOneWidget);
    });

    testWidgets('fits a small screen with large text', (tester) async {
      await openWeek(tester, size: const Size(320, 640), textScale: 1.5);
      await tester.ensureVisible(startButton);
      await tester.pumpAndSettle();
      expect(tester.getSize(startButton).height, greaterThanOrEqualTo(44));
      await tester.tap(startButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('screen readers hear the freezes after the stickers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester, await testStore());
    expect(find.bySemanticsLabel('Streak'), findsOneWidget);
    expect(find.bySemanticsLabel('Pelindung streak: 0 dari 2'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a box follows its chapter and opens from here', (tester) async {
    final progress = await testStore({_ids.first});
    await open(tester, progress);
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
    await tester.ensureVisible(find.text('HTML dasar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HTML dasar'));
    await tester.pumpAndSettle();
    expect(find.text('Kotak ini masih terkunci'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(RewardsScreen), findsOneWidget);

    for (final id in _ids) {
      await progress.markDone(id);
    }
    await tester.pumpAndSettle();
    expect(find.text('Siap dibuka'), findsOneWidget);
    await progress.claim('html-basics');
    await tester.pumpAndSettle();
    expect(find.text('Sudah dibuka'), findsOneWidget);
  });

  testWidgets('a chapter without lessons cannot be tapped', (tester) async {
    await open(tester, await testStore());
    expect(find.text('Segera hadir'), findsOneWidget);
    await tester.ensureVisible(find.text('Bab B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bab B'));
    await tester.pumpAndSettle();
    expect(find.byType(RewardScreen), findsNothing);
    expect(find.byType(RewardsScreen), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await open(
      tester,
      await testStore(_ids.toSet()),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(RewardsScreen), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Bab B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
