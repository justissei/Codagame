import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/profile_edit_screen.dart';
import 'package:kodelima/screens/profile_screen.dart';
import 'package:kodelima/screens/settings_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/widgets/sticker_tile.dart';
import 'package:kodelima/widgets/study_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late ProgressStore progress;
  late FakeBackend backend;

  Future<void> open(
    WidgetTester tester,
    String url, {
    Set<String> done = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
    Future<void> Function()? before,
  }) async {
    progress = await testStore(done);
    backend = FakeBackend(userId: 'nama');
    await progress.adopt('nama');
    await before?.call();
    await pumpApp(
      tester,
      url,
      course: rewardCourse(),
      progress: progress,
      account: AccountSync(progress, backend: backend, xpOf: (_) => 10),
      size: size,
      textScale: textScale,
      mode: mode,
    );
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  FilledButton save(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Simpan'));

  testWidgets('an empty profile shows no more than there is', (tester) async {
    await open(tester, '/profile');
    expect(find.text('Belum ada nama'), findsOneWidget);
    expect(find.textContaining('Calon'), findsNothing);
    expect(find.text('0 hari'), findsOneWidget);
    expect(find.text('Pemula'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
    // The menu's icon and the photo.
    expect(find.byType(StickerTile), findsOneWidget);
  });

  testWidgets('a filled one shows it all, in the order of the design', (
    tester,
  ) async {
    await open(
      tester,
      '/profile',
      done: {'a/01-one', 'a/02-two'},
      before: () async {
        await progress.setName('Rani');
        await progress.setAbout((
          role: 'frontend',
          bio: 'Lagi belajar HTML.',
          // Not open yet, and unknown: both stay away.
          stickers: 'firstTile,arsitek,nope',
        ));
      },
    );
    final order = [
      for (final f in [
        find.text('Rani').first,
        find.text('Calon front end'),
        find.text('Lagi belajar HTML.'),
        find.bySemanticsLabel('Stiker: Ubin pertama'),
        find.text('Ubah profil'),
        find.text('Streak terpanjang'),
        find.text('Rank'),
        find.text('XP'),
        find.text('Fullstack'),
        find.byType(StudyCalendar),
      ])
        tester.getTopLeft(f).dy,
    ];
    expect(order, [...order]..sort());
    expect(find.bySemanticsLabel('XP\n20'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
    expect(
      tester.getSize(find.byType(ProfilePhoto).first).width,
      112,
      reason: 'the photo leads',
    );
  });

  testWidgets('the gear opens Pengaturan and leads back', (tester) async {
    await open(tester, '/profile');
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('everything is saved at once and reaches the account', (
    tester,
  ) async {
    await open(tester, '/profile', done: {'a/01-one'});
    await tapOn(tester, find.text('Ubah profil'));
    expect(save(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('name')), '  Rani ');
    await tester.enterText(find.byKey(const ValueKey('bio')), 'Halo  semua');
    await tapOn(tester, find.text('Calon back end'));
    await tapOn(tester, find.bySemanticsLabel('Ubin pertama'));
    expect(find.text('1 dari 4 dipilih'), findsOneWidget);
    expect(progress.name, '', reason: 'not before Simpan');
    await tapOn(tester, find.text('Simpan'));
    expect(find.byType(ProfileEditScreen), findsNothing);
    const about = (role: 'backend', bio: 'Halo semua', stickers: 'firstTile');
    expect((progress.name, progress.about), ('Rani', about));
    expect((backend.names['nama'], backend.abouts['nama']), ('Rani', about));
    expect(find.text('Calon back end'), findsOneWidget);

    await tester.tap(navTab('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Rani'), findsOneWidget);
  });

  testWidgets('leaving with changes asks first', (tester) async {
    await open(tester, '/profile');
    await tapOn(tester, find.text('Ubah profil'));
    await tester.enterText(find.byKey(const ValueKey('name')), 'Rani');
    await tester.pump();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut mengubah'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(progress.name, '');
  });

  testWidgets('no more than four stickers fit', (tester) async {
    await open(
      tester,
      '/profile/edit',
      done: {'a/01-one'},
      before: () async {
        for (final id in ['html-basics', 'css-basics', 'js-basics']) {
          await progress.claim(id);
        }
        await progress.mergeCoins([
          (kind: 'purchase', ref: 'sticker-riak', amount: -50),
        ]);
      },
    );
    for (final s in ['Ubin pertama', 'Kurung siku', 'Riak', 'Lapis warna']) {
      await tapOn(tester, find.bySemanticsLabel(s));
    }
    expect(find.text('4 dari 4 dipilih'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Saklar'));
    expect(find.text('4 dari 4 dipilih'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Riak'));
    await tapOn(tester, find.bySemanticsLabel('Saklar'));
    await tapOn(tester, find.text('Simpan'));
    expect(progress.about.stickers, 'firstTile,html,css,js');
  });

  testWidgets('news from the account shows, but not over what is typed', (
    tester,
  ) async {
    await open(tester, '/profile/edit');
    String typed() => tester
        .widget<TextField>(find.byKey(const ValueKey('name')))
        .controller!
        .text;
    await progress.mergeName('Rani');
    await tester.pump();
    expect(typed(), 'Rani');
    await tester.enterText(find.byKey(const ValueKey('name')), 'Sar');
    await progress.mergeName('Budi');
    await tester.pump();
    expect(typed(), 'Sar');
  });

  for (final url in ['/profile', '/profile/edit']) {
    testWidgets('$url fits a small screen with large text, in dark mode', (
      tester,
    ) async {
      await open(
        tester,
        url,
        done: {'a/01-one'},
        size: const Size(320, 568),
        textScale: 2,
        mode: ThemeMode.dark,
        before: () async {
          await progress.setName('W' * 50);
          await progress.setAbout((
            role: 'design',
            bio: 'kata ' * 30,
            stickers: 'firstTile',
          ));
        },
      );
      expect(tester.takeException(), isNull);
    });
  }
}
