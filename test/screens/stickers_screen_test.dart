import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/stickers.dart';
import 'package:kodelima/widgets/sticker_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

void main() {
  testWidgets('lists every sticker by rarity, opened or not', (tester) async {
    await pumpApp(
      tester,
      '/stickers',
      course: rewardCourse(),
      progress: await testStore({'a/01-one'}),
    );
    for (final r in Rarity.values) {
      expect(find.text(r.title), findsOneWidget);
    }
    for (final s in Sticker.values) {
      expect(find.text(s.title), findsOneWidget);
    }
    expect(find.text('1 dari 5 terbuka'), findsNWidgets(1));
    // The photo, and every sticker but the first.
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(20));
    expect(find.text('Kotak HTML dasar'), findsOneWidget);
  });

  testWidgets('an opened sticker becomes the photo and comes off again', (
    tester,
  ) async {
    final progress = await testStore({'a/01-one'});
    await pumpApp(
      tester,
      '/stickers',
      course: rewardCourse(),
      progress: progress,
    );
    await tester.tap(find.text('Kurung siku'));
    expect(progress.photo, isNull);

    await tester.tap(find.text('Ubin pertama'));
    await tester.pumpAndSettle();
    expect(progress.photo, 'firstTile');
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Ubin pertama'));
    await tester.pumpAndSettle();
    expect(progress.photo, isNull);
  });

  testWidgets('the photo shows on Beranda and in Ubah profil', (tester) async {
    final progress = await testStore({'a/01-one'});
    await pumpApp(tester, '/', course: rewardCourse(), progress: progress);
    expect(find.byType(StickerTile), findsNothing);
    await progress.setPhoto('firstTile');
    await tester.pumpAndSettle();
    expect(find.byType(StickerTile), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(
      tester,
      '/profile/edit',
      course: rewardCourse(),
      progress: progress,
    );
    await tester.tap(find.text('Stiker "Ubin pertama"'));
    await tester.pumpAndSettle();
    expect(find.text('Mythic'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah profil'), findsOneWidget);
  });

  testWidgets('Koleksi shows the level and leads here and back', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/rewards',
      course: rewardCourse(),
      progress: await testStore({'a/01-one', 'a/02-two'}),
    );
    expect(find.text('Level 2, Pemula'), findsOneWidget);
    expect(find.text('20 XP, 30 lagi ke level 3'), findsOneWidget);
    await tester.tap(find.text('1 dari 21 terbuka'));
    await tester.pumpAndSettle();
    expect(find.text('Foto profil'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Level 2, Pemula'), findsOneWidget);
  });

  testWidgets('a popup tells when a level is reached', (tester) async {
    final progress = await testStore({'a/01-one'});
    Future<void> show(String url) async {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, url, course: rewardCourse(), progress: progress);
    }

    await show('/lesson/a/01-one/done');
    expect(find.textContaining('Naik ke level'), findsNothing);
    await progress.markDone('a/02-two');
    await show('/lesson/a/02-two/done');
    expect(find.text('Naik ke level 2'), findsOneWidget);
    await tester.tap(find.text('Oke'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Naik ke level'), findsNothing);
    await show('/lesson/a/02-two/done?repeat=1');
    expect(find.textContaining('Naik ke level'), findsNothing);
  });

  testWidgets('the last lesson of a class leads to what it brought', (
    tester,
  ) async {
    final progress = await testStore({'a/01-one'});
    Future<void> show(String query) async {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(
        tester,
        '/lesson/a/02-two/done$query',
        course: rewardCourse(),
        progress: progress,
      );
    }

    await progress.markDone('a/02-two');
    await show('');
    expect(find.text('Lihat hasil kelas'), findsNothing);
    await progress.markDone('a/03-three');
    await show('?repeat=1');
    expect(find.text('Lihat hasil kelas'), findsNothing);
    await show('');
    await tester.tap(find.text('Lihat hasil kelas'));
    await tester.pumpAndSettle();
    expect(find.text('Kelas HTML dasar selesai!'), findsOneWidget);
    expect(find.text('+30'), findsOneWidget);
    expect(find.text('Badge kelas'), findsOneWidget);
    expect(find.text('HTML'), findsOneWidget);
    expect(find.text('Keping'), findsNothing, reason: 'a guest');
  });

  testWidgets('a mini project can bring a new tier', (tester) async {
    FakeSandbox.install();
    final progress = await testStore({'a/01-one', 'a/project'});
    await pumpApp(
      tester,
      '/lesson/a/project/done',
      course: projectCourse(),
      progress: progress,
    );
    expect(find.text('Rank-mu naik jadi Perakit.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pumpApp(
      tester,
      '/lesson/a/project/done?repeat=1',
      course: projectCourse(),
      progress: progress,
    );
    expect(find.textContaining('Naik ke level'), findsNothing);
  });

  testWidgets('the popup for a level fits a small screen with large text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(
        tester,
        '/lesson/a/02-two/done',
        course: rewardCourse(),
        progress: await testStore({'a/01-one', 'a/02-two'}),
        size: const Size(320, 480),
        textScale: 2,
        mode: mode,
      );
      expect(find.text('Naik ke level 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    semantics.dispose();
  });

  testWidgets('fits a small screen with large text, in dark mode', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/stickers',
      course: rewardCourse(),
      progress: await testStore({'a/01-one'}),
      size: const Size(320, 568),
      textScale: 2,
      mode: ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
