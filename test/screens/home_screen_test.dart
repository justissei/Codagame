import 'package:kodelima/logic/stickers.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/screens/path_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/panel.dart';
import 'package:kodelima/widgets/sticker_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixtures.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
}) => pumpApp(tester, '/', size: size, textScale: textScale, mode: mode);

(IconData?, Color?) _streakIcon(WidgetTester tester) {
  final icon = tester.widget<Icon>(
    find.descendant(of: find.byType(Panel), matching: find.byType(Icon)).first,
  );
  return (icon.icon, icon.color);
}

void main() {
  testWidgets('fresh start points at first lesson', (tester) async {
    await pumpHome(tester);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Bab A · Pelajaran 1 · 3 menit'), findsOneWidget);
    expect(find.text('Terakhir dipelajari'), findsNothing);
    expect(find.text('Kelas baru'), findsNothing);
    expect(
      find.text('Penuhi target hari ini supaya kotaknya terisi.'),
      findsOneWidget,
    );
    expect(find.textContaining('XP'), findsNothing);
    expect(find.text('Fullstack'), findsOneWidget);
    expect(find.text('0 dari 3 pelajaran'), findsOneWidget);
    expect(find.text('Belum ada streak'), findsOneWidget);
    expect(_streakIcon(tester), (
      Icons.local_fire_department,
      Palette.light.inkMuted,
    ));
    expect(find.text('Target hari ini: 0 dari 1 pelajaran'), findsOneWidget);
  });

  testWidgets('after one lesson the floor advances', (tester) async {
    await pumpApp(tester, '/', progress: await testStore({'a/01-one'}));
    // In the bar, and on the card of the roadmap.
    expect(find.text('1 dari 3 pelajaran'), findsNWidgets(2));
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      closeTo(1 / 3, 0.001),
    );
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('Level 1, Pemula · 10 XP'), findsOneWidget);
  });

  testWidgets('all done shows finished panel', (tester) async {
    await pumpApp(
      tester,
      '/',
      progress: await testStore({'a/01-one', 'a/02-two', 'a/03-three'}),
    );
    expect(find.text('Semua pelajaran yang ada sudah selesai'), findsOneWidget);
    expect(find.text('Lanjutkan pelajaran'), findsNothing);
    expect(find.text('3 dari 3 pelajaran'), findsNWidgets(2));
    expect(find.textContaining('Mengulang pelajaran juga'), findsOneWidget);
    expect(find.text('Target hari ini: 0 dari 1 pelajaran'), findsOneWidget);
  });

  testWidgets('finishing a lesson updates Beranda', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Lanjutkan pelajaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Benar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cek jawaban'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Balik ke beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('1 dari 3 pelajaran'), findsNWidgets(2));
  });

  testWidgets('shows the streak and the goal of today', (tester) async {
    var now = DateTime(2026, 1, 1, 8);
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load(now: () => now);
    await store.markDone('a/01-one');
    now = DateTime(2026, 1, 2, 8);
    await store.setGoal(2);
    await store.markDone('a/02-two');
    await pumpApp(tester, '/', progress: store);
    expect(find.text('Streak 1 hari'), findsOneWidget);
    expect(_streakIcon(tester), (
      Icons.local_fire_department,
      Palette.light.flame,
    ));
    expect(find.text('Level 2, Pemula · 20 XP'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Kamis terisi, hari ini Jumat, belum terisi'),
      findsOneWidget,
    );
    expect(find.textContaining('supaya kotaknya terisi'), findsNothing);
    expect(find.text('Target hari ini: 1 dari 2 pelajaran'), findsOneWidget);

    await store.markDone('a/01-one');
    await tester.pump();
    expect(find.text('Streak 2 hari'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Kamis terisi, hari ini Jumat, sudah terisi'),
      findsOneWidget,
    );
    expect(find.text('Target hari ini tercapai'), findsOneWidget);

    now = DateTime(2026, 1, 3, 8);
    store.refreshDay();
    await tester.pump();
    expect(find.text('Target hari ini: 0 dari 2 pelajaran'), findsOneWidget);
  });

  testWidgets('an empty week asks for the goal without a number', (
    tester,
  ) async {
    final store = await testStore();
    await store.setGoal(3);
    await store.markDone('a/01-one');
    await store.markDone('a/02-two');
    // Today still counts by the goal of 3, so "3 left" would be wrong.
    await store.setGoal(5);
    await pumpApp(tester, '/', progress: store);
    expect(
      find.text('Penuhi target hari ini supaya kotaknya terisi.'),
      findsOneWidget,
    );
  });

  testWidgets('a protected day has a shield and an explanation', (
    tester,
  ) async {
    var now = DateTime(2026);
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load(now: () => now);
    for (var day = 1; day <= 7; day++) {
      now = DateTime(2026, 1, day, 8);
      await store.markDone('a/01-one');
    }
    await pumpApp(tester, '/', progress: store);
    expect(find.text('1 pelindung streak'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsNothing);

    now = DateTime(2026, 1, 9, 8);
    store.refreshDay();
    await tester.pump();
    expect(find.text('Streak 7 hari, dijaga pelindung'), findsOneWidget);
    expect(_streakIcon(tester), (Icons.ac_unit, Palette.light.ice));
    expect(find.text('Level 1, Pemula · 10 XP'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    expect(
      find.text('Hari bertanda perisai ditutup pelindung streak.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Kamis ditutup pelindung streak')),
      findsOneWidget,
    );
    // Read one by one, the days before the sentence about them.
    final read = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    final week = read.sublist(read.indexOf('Minggu ini'));
    expect(week.take(4), [
      'Minggu ini',
      startsWith('Senin terisi'),
      'Hari bertanda perisai ditutup pelindung streak.',
      'Level 1, Pemula · 10 XP',
    ]);
  });

  testWidgets('a double XP that can be started leads to Koleksi', (
    tester,
  ) async {
    var now = DateTime(2026);
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load(now: () => now);
    for (var day = 1; day <= 7; day++) {
      now = DateTime(2026, 1, day, 8);
      await store.markDone('a/01-one');
    }
    await pumpApp(tester, '/', progress: store);
    final row = find.text('XP dobel 30 menit, berlaku sampai besok');
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Mulai XP dobel'), findsOneWidget);

    await store.claim('xp-week');
    await tester.tap(navTab('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Minggu ini'), findsOneWidget);
    expect(find.textContaining('XP dobel'), findsNothing);
  });

  group('last studied', () {
    Future<void> leave(WidgetTester tester) async {
      await leaveLesson(tester);
      if (find.byTooltip('Kembali').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
      }
      await tester.tap(navTab('Beranda'));
      await tester.pumpAndSettle();
    }

    testWidgets('a lesson from the roadmap shows the roadmap', (tester) async {
      await pumpHome(tester);
      await tester.tap(find.text('Lanjutkan pelajaran'));
      await tester.pumpAndSettle();
      await leave(tester);
      expect(find.text('Terakhir dipelajari'), findsOneWidget);
      expect(find.text('Bab A'), findsNothing);
      await tester.ensureVisible(find.text('Fullstack').last);
      await tester.tap(find.text('Fullstack').last);
      await tester.pumpAndSettle();
      expect(find.byType(PathScreen), findsOneWidget);
    });

    testWidgets('a lesson from Kelas shows the class, also after the next', (
      tester,
    ) async {
      final store = await testStore();
      await pumpApp(tester, '/classes', progress: store);
      await tester.tap(find.text('Bab A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pelajaran satu'));
      await tester.pumpAndSettle();
      for (final label in ['Lanjut', 'Benar', 'Cek jawaban', 'Lanjut']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Satu lagi'));
      await tester.pumpAndSettle();
      expect(store.recent, ['class/a']);
      await leave(tester);
      await tester.ensureVisible(find.text('Bab A'));
      await tester.tap(find.text('Bab A'));
      await tester.pumpAndSettle();
      expect(find.byType(ClassScreen), findsOneWidget);
      expect(find.text('1 dari 3 pelajaran selesai'), findsOneWidget);
    });
  });

  testWidgets('a new class shows until it is studied', (tester) async {
    final chapters = testCourse(secondChapter: true).chapters;
    final course = courseOf(chapters, added: [chapters.last]);
    final store = await testStore();
    await pumpApp(tester, '/', course: course, progress: store);
    expect(find.text('Kelas baru'), findsOneWidget);
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
    await store.visited('class/b');
    await tester.pumpAndSettle();
    expect(find.text('Kelas baru'), findsNothing);
    expect(find.text('Bab B'), findsOneWidget, reason: 'last studied');
    expect(find.text('Baru'), findsNothing);
  });

  testWidgets('the photo is the last tab and opens Pengaturan', (tester) async {
    final store = await testStore({'a/01-one'});
    await store.setPhoto(Sticker.values.first.name);
    await pumpApp(tester, '/', progress: store);
    final photo = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byType(ProfilePhoto),
    );
    expect(
      find.descendant(of: photo.first, matching: find.byType(ClipOval)),
      findsOneWidget,
    );
    await tester.tap(photo.first);
    await tester.pumpAndSettle();
    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
  });

  testWidgets('continue opens the lesson route', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Lanjutkan pelajaran'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsOneWidget);
  });

  testWidgets('back from the lesson returns to Beranda', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Lanjutkan pelajaran'));
    await tester.pumpAndSettle();
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('home builds in dark theme', (tester) async {
    await pumpHome(tester, mode: ThemeMode.dark);
    final context = tester.element(find.text('Kodelima'));
    expect(Theme.of(context).extension<Palette>(), Palette.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home fits 320 wide at 1.3 text scale', (tester) async {
    await pumpHome(tester, size: const Size(320, 640), textScale: 1.3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home content capped at 720', (tester) async {
    await pumpHome(tester, size: const Size(1280, 800));
    expect(tester.getSize(find.byType(ListView)).width, lessThanOrEqualTo(720));
  });

  testWidgets('continue button is at least 48 tall', (tester) async {
    await pumpHome(tester);
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('titles and boxes have the same size in every tab', (
    tester,
  ) async {
    double fontSize(String label) => fontSizeOf(tester, find.text(label).first);
    double boxHeight(String title, Type box) => tester
        .getSize(
          find.ancestor(of: find.text(title), matching: find.byType(box)).first,
        )
        .height;

    await pumpHome(tester);
    expect(fontSize('Kodelima'), 24);
    // Smaller, so that the roadmap bar above it leads.
    expect(fontSize('Pelajaran satu'), 16);
    expect(fontSize('Minggu ini'), 18);

    await tester.tap(navTab('Jalur'));
    await tester.pumpAndSettle();
    expect(fontSize('Fullstack'), 24);
    expect(fontSize('1. Dasar web'), 18);
    expect(fontSize('Bab B'), 16);
    expect(boxHeight('Bab B', InkWell), greaterThanOrEqualTo(56));

    await tester.tap(navTab('Pengaturan'));
    await tester.pumpAndSettle();
    expect(fontSize('Pengaturan'), 24);
  });

  testWidgets('greets by name, and a long name still fits', (tester) async {
    final progress = await testStore();
    await progress.setName('Rani');
    await pumpApp(tester, '/', progress: progress);
    expect(find.text('Halo, Rani'), findsOneWidget);
    expect(find.text('Kodelima'), findsNothing);

    await progress.setName('W' * 50);
    await pumpApp(
      tester,
      '/',
      progress: progress,
      size: const Size(320, 568),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });
}
