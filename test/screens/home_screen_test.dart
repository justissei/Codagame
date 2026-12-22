import 'package:codagame/router.dart';
import 'package:codagame/theme/app_theme.dart';
import 'package:codagame/theme/palette.dart';
import 'package:codagame/widgets/tile_floor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp.router(
        theme: buildTheme(Palette.light, Brightness.light),
        darkTheme: buildTheme(Palette.dark, Brightness.dark),
        themeMode: mode,
        routerConfig: createRouter(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home shows sketch copy', (tester) async {
    await pumpHome(tester);
    for (final text in [
      'Codagame',
      'Judul dan paragraf',
      'Lanjutkan pelajaran',
      '3 dari 10 selesai',
      'CSS dasar',
      'JavaScript dasar',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Belum mulai'), findsNWidgets(2));
    expect(find.text('HTML dasar · Pelajaran 4 · 4 menit'), findsOneWidget);
    expect(find.textContaining('kemarin'), findsNothing);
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
    expect(find.text('Pelajaran html-basics-04'), findsOneWidget);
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
    final context = tester.element(find.text('Codagame'));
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
}
