import 'dart:io';

import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/stickers.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/screens/home_screen.dart';
import 'package:kodelima/screens/lesson_screen.dart';
import 'package:kodelima/screens/profile_screen.dart';
import 'package:kodelima/screens/reward_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/sticker_tile.dart';
import 'package:kodelima/widgets/tap_row.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
}) => pumpApp(tester, '/', size: size, textScale: textScale, mode: mode);

/// The box with this title, such as Target and Streak.
Finder _box(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(TapCard));

(IconData?, Color?) _streakIcon(WidgetTester tester) {
  final icon = tester.widget<Icon>(
    find.descendant(of: _box('Streak'), matching: find.byType(Icon)),
  );
  return (icon.icon, icon.color);
}

/// Whether everything is on screen without scrolling.
bool _fits(WidgetTester tester) =>
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .maxScrollExtent ==
    0;

late final Course _realCourse;

void main() {
  setUpAll(() async {
    // The test's own font is much wider than the real one.
    final font = FontLoader('Lexend');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      final bytes = File('assets/fonts/Lexend-$weight.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
    _realCourse = await loadCourse((path) => File(path).readAsString());
  });

  testWidgets('fresh start points at first lesson', (tester) async {
    await pumpHome(tester);
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('0 dari 3'), findsOneWidget);
    expect(find.text('Pelajaran satu · 3 menit'), findsOneWidget);
    expect(find.text('Penuhi target, kotaknya terisi.'), findsOneWidget);
    expect(find.textContaining('XP'), findsNothing);
    expect(find.text('0 dari 1'), findsOneWidget);
    expect(find.text('0 hari'), findsOneWidget);
    expect(_streakIcon(tester), (
      Icons.local_fire_department,
      Palette.light.inkMuted,
    ));
    expect(find.text('Ulangi'), findsNothing, reason: 'nothing done yet');
    expect(find.text('Toko'), findsNothing, reason: 'no account server');
  });

  testWidgets('after one lesson the floor advances', (tester) async {
    await pumpApp(tester, '/', progress: await testStore({'a/01-one'}));
    expect(find.text('1 dari 3'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      closeTo(1 / 3, 0.001),
    );
    expect(find.text('Pelajaran dua · 3 menit'), findsOneWidget);
  });

  testWidgets('all done shows finished panel', (tester) async {
    await pumpApp(
      tester,
      '/',
      progress: await testStore({'a/01-one', 'a/02-two', 'a/03-three'}),
    );
    expect(find.text('Semua pelajaran yang ada sudah selesai'), findsOneWidget);
    expect(find.text('Lanjutkan pelajaran'), findsNothing);
    expect(find.textContaining('Mengulang pelajaran juga'), findsOneWidget);
    expect(find.text('0 dari 1'), findsOneWidget);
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
    expect(find.text('Pelajaran dua · 3 menit'), findsOneWidget);
    expect(find.text('1 dari 3'), findsOneWidget);
    expect(find.text('Tercapai'), findsOneWidget);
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
    expect(find.text('1 hari'), findsOneWidget);
    expect(find.text('Masih jalan'), findsOneWidget);
    expect(_streakIcon(tester), (
      Icons.local_fire_department,
      Palette.light.flame,
    ));
    expect(find.text('2 pelajaran · 20 XP'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('Kamis terisi, hari ini Jumat, belum terisi'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('supaya kotaknya terisi'), findsNothing);
    expect(find.text('1 dari 2'), findsOneWidget);

    await store.markDone('a/01-one');
    await tester.pumpAndSettle();
    expect(find.text('2 hari'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('Kamis terisi, hari ini Jumat, sudah terisi'),
      ),
      findsOneWidget,
    );
    expect(find.text('Tercapai'), findsOneWidget);
    expect(find.text('3 pelajaran · 20 XP'), findsOneWidget, reason: 'repeat');

    now = DateTime(2026, 1, 3, 8);
    store.refreshDay();
    await tester.pumpAndSettle();
    expect(find.text('0 dari 2'), findsOneWidget);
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
    expect(find.text('1 pelindung'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsNothing);

    now = DateTime(2026, 1, 9, 8);
    store.refreshDay();
    await tester.pump();
    expect(find.text('7 hari'), findsOneWidget);
    expect(find.text('Dijaga pelindung'), findsOneWidget);
    expect(_streakIcon(tester), (Icons.ac_unit, Palette.light.ice));
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Kamis ditutup pelindung streak')),
      findsOneWidget,
    );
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

  testWidgets('a new class shows until it is studied', (tester) async {
    final chapters = testCourse(secondChapter: true).chapters;
    final course = courseOf(chapters, added: [chapters.last]);
    final store = await testStore();
    await pumpApp(tester, '/', course: course, progress: store);
    expect(find.text('Kelas baru: Bab B'), findsOneWidget);
    await tester.tap(find.text('Kelas baru: Bab B'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await store.visited('class/b');
    await tester.pumpAndSettle();
    expect(find.text('Kelas baru: Bab B'), findsNothing);
  });

  testWidgets('a box that is ready goes before a new class', (tester) async {
    final chapters = [
      rewardCourse().chapters.first,
      testCourse(secondChapter: true).chapters.last,
    ];
    await pumpApp(
      tester,
      '/',
      course: courseOf(chapters, added: [chapters.last]),
      progress: await testStore({'a/01-one', 'a/02-two', 'a/03-three'}),
    );
    expect(find.textContaining('Kelas baru'), findsNothing);
    await tester.tap(find.text('Kotak HTML dasar siap dibuka'));
    await tester.pumpAndSettle();
    expect(find.byType(RewardScreen), findsOneWidget);
  });

  testWidgets('the boxes lead to the goal and the calendar', (tester) async {
    final store = await testStore({'a/01-one'});
    await store.setReminder(19 * 60);
    await pumpApp(tester, '/', progress: store, size: const Size(360, 640));
    expect(find.text('Pengingat 19.00'), findsOneWidget);
    await tester.tap(_box('Target hari ini'));
    await tester.pumpAndSettle();
    expect(find.text('Berapa pelajaran sehari?'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    // Twice, because Profil stays alive and may have been scrolled since.
    for (var i = 0; i < 2; i++) {
      await tester.tap(_box('Streak'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bulan sebelumnya').hitTestable(), findsOneWidget);
      await tester.drag(find.byType(ProfileScreen), const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bulan sebelumnya').hitTestable(), findsNothing);
      await tester.tap(navTab('Beranda'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Ulangi opens the lesson left alone the longest', (tester) async {
    var now = DateTime(2026, 1, 1, 8);
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load(now: () => now);
    await store.markDone('a/01-one');
    now = DateTime(2026, 1, 2, 8);
    await store.markDone('a/02-two');
    now = DateTime(2026, 1, 3, 8);
    await store.markDone('a/01-one');
    await pumpApp(tester, '/', progress: store);
    await tester.tap(find.text('Ulangi'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<LessonScreen>(find.byType(LessonScreen)).lesson.id,
      'a/02-two',
    );
  });

  testWidgets('fits 360 x 800 without scrolling', (tester) async {
    // Without the phone's own bars at the top and the bottom.
    const size = Size(360, 750);
    final all = {for (final l in _realCourse.lessons) l.id};
    for (final done in [
      <String>{},
      all.take(13).toSet(),
      all.take(20).toSet(),
      all,
    ]) {
      final store = await testStore(done);
      await store.setName('Rani');
      await pumpApp(
        tester,
        '/',
        course: _realCourse,
        progress: store,
        account: AccountSync(store, backend: FakeBackend(), xpOf: (_) => 10),
        size: size,
      );
      expect(_fits(tester), isTrue, reason: '${done.length} done');
    }
  });

  testWidgets('the photo is the last tab and opens Profil', (tester) async {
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
    expect(find.text('Ubah profil'), findsOneWidget);
  });

  testWidgets('continue opens the lesson route', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Lanjutkan pelajaran'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOneWidget);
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
    expect(fontSize('Bab A'), 18);
    expect(fontSize('Pelajaran satu · 3 menit'), 16);
    expect(tester.widget<Text>(find.text('0 hari')).style!.fontSize, 24);
    expect(fontSize('Minggu ini'), 18);

    await tester.tap(navTab('Jalur'));
    await tester.pumpAndSettle();
    expect(fontSize('Fullstack'), 24);
    expect(fontSize('1. Dasar web'), 18);
    expect(fontSize('Bab B'), 16);
    expect(boxHeight('Bab B', InkWell), greaterThanOrEqualTo(56));

    await tester.tap(navTab('Profil'));
    await tester.pumpAndSettle();
    expect(fontSize('Belum ada nama'), 24);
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
