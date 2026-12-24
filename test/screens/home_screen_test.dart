import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/panel.dart';
import 'package:kodelima/widgets/tile_floor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
}) => pumpApp(tester, '/', size: size, textScale: textScale, mode: mode);

void main() {
  testWidgets('fresh start points at first lesson', (tester) async {
    await pumpHome(tester);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Bab A · Pelajaran 1 · 3 menit'), findsOneWidget);
    expect(find.text('0 XP'), findsOneWidget);
    expect(find.text('0 dari 3 selesai'), findsOneWidget);
    expect(find.text('Segera hadir'), findsOneWidget);
    expect(find.textContaining('hari'), findsNothing, reason: 'no streak yet');
  });

  testWidgets('after one lesson the floor advances', (tester) async {
    await pumpApp(tester, '/', progress: await testStore({'a/01-one'}));
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('10 XP'), findsOneWidget);
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
  });

  testWidgets('all done shows finished panel', (tester) async {
    await pumpApp(
      tester,
      '/',
      progress: await testStore({'a/01-one', 'a/02-two', 'a/03-three'}),
    );
    expect(find.text('Semua pelajaran yang ada sudah selesai'), findsOneWidget);
    expect(find.text('Lanjutkan pelajaran'), findsNothing);
    expect(find.text('3 dari 3 selesai'), findsOneWidget);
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
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
  });

  testWidgets('tile floor stays at most 360 wide on desktop', (tester) async {
    await pumpHome(tester, size: const Size(1280, 800));
    expect(
      tester.getSize(find.byType(TileFloor)).width,
      lessThanOrEqualTo(360),
    );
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
    expect(fontSize('Pelajaran satu'), 18);
    expect(fontSize('Bab A'), 18);
    expect(fontSize('Bab B'), 18);
    final box = boxHeight('Bab B', Panel);
    expect(box, greaterThanOrEqualTo(56));

    await tester.tap(find.text('Jalur'));
    await tester.pumpAndSettle();
    expect(fontSize('Peta jalur'), 24);
    expect(fontSize('Bab B'), 18);
    expect(fontSize('Pelajaran satu'), 16);
    expect(boxHeight('Bab B', InkWell), box);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(fontSize('Pengaturan'), 24);
  });
}
