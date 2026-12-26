import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/exercises/tap_piece.dart';
import 'package:kodelima/screens/settings_account_screen.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/motion.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/tap_row.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

void main() {
  Transform growing(WidgetTester tester) =>
      tester.widget(find.byKey(const ValueKey('grow')));

  Future<void> pumpDialog(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: TapOrigin(
        child: Builder(
          builder: (context) => Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const GrowFromTap(child: Text('Hai')),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('a dialog grows out of the tapped button', (tester) async {
    await pumpDialog(tester);
    final button = tester.getCenter(find.text('Buka'));
    await tester.tap(find.text('Buka'));
    await tester.pump();
    final from = (growing(tester).alignment! as Alignment).alongSize(
      const Size(800, 600),
    );
    expect(from.dx, closeTo(button.dx, 1));
    expect(from.dy, closeTo(button.dy, 1));
    await tester.pumpAndSettle();
    expect(growing(tester).transform.entry(0, 0), 1);
  });

  double scaleOf(WidgetTester tester, Finder pressed) => tester
      .widget<ScaleTransition>(
        find
            .descendant(of: pressed, matching: find.byType(ScaleTransition))
            .first,
      )
      .scale
      .value;

  testWidgets('even the quickest tap shows, on every kind of button', (
    tester,
  ) async {
    Widget row(Widget child) => Material(child: child);
    for (final (button, least) in [
      (FilledButton(onPressed: () {}, child: const Text('a')), 0.96),
      (TextButton(onPressed: () {}, child: const Text('a')), Pressable.small),
      (
        IconButton(onPressed: () {}, icon: const Icon(Icons.close)),
        Pressable.small,
      ),
      (TapCard(label: 'a', onTap: () {}, child: const Text('a')), 0.96),
      (TapPiece(text: 'a', semanticsLabel: 'a', onTap: () {}), 0.96),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Palette.light, Brightness.light),
          home: ListView(children: [Center(child: row(button))]),
        ),
      );
      final pressed = find.byType(Pressable);
      expect(scaleOf(tester, pressed), 1);
      await tester.tap(pressed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scaleOf(tester, pressed), least, reason: '$button');
      await tester.pumpAndSettle();
      expect(scaleOf(tester, pressed), 1);
    }
  });

  testWidgets('a scroll, a disabled button and reduce-motion do not press', (
    tester,
  ) async {
    Future<void> pump({bool enabled = true, bool still = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: still),
              child: Center(
                child: Pressable(
                  enabled: enabled,
                  child: const SizedBox.square(dimension: 200),
                ),
              ),
            ),
          ),
        );
    final box = find.byType(Pressable);
    for (final (enabled, still) in [(false, false), (true, true)]) {
      await pump(enabled: enabled, still: still);
      final finger = await tester.startGesture(tester.getCenter(box));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scaleOf(tester, box), 1);
      await finger.up();
    }
    await pump();
    final finger = await tester.startGesture(tester.getCenter(box));
    await finger.moveBy(const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(scaleOf(tester, box), 1, reason: 'let go while still touched');
    await finger.up();
  });

  testWidgets('a button in a card does not press the card', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: Pressable(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Pressable(child: SizedBox.square(dimension: 60)),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Pressable).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(scaleOf(tester, find.byType(Pressable).last), 0.96);
    expect(scaleOf(tester, find.byType(Pressable).first), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a list rises in one by one, at once under reduce-motion', (
    tester,
  ) async {
    Future<List<double>> opacities(bool reduceMotion) async {
      await tester.pumpWidget(
        MediaQuery(
          key: ValueKey(reduceMotion),
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: Rise.all(const [Text('a'), Text('b'), Text('c')]),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      return [
        for (final t in tester.widgetList<FadeTransition>(
          find.byType(FadeTransition),
        ))
          t.opacity.value,
      ];
    }

    final [a, b, c] = await opacities(false);
    expect(a, greaterThan(b));
    expect(b, greaterThan(c));
    expect(await opacities(true), [1, 1, 1]);
  });

  testWidgets('the photo on Beranda leads to Akun, chosen or not', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsScreen), findsOneWidget);
  });

  test('a pressed thing gets no box, keyboard focus keeps its colour', () {
    final theme = buildTheme(Palette.light, Brightness.light);
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(theme.highlightColor, Colors.transparent);
    expect(theme.focusColor, isNot(Colors.transparent));
    for (final overlay in [
      theme.filledButtonTheme.style!.overlayColor,
      theme.textButtonTheme.style!.overlayColor,
      theme.iconButtonTheme.style!.overlayColor,
      theme.segmentedButtonTheme.style!.overlayColor,
      theme.navigationBarTheme.overlayColor,
    ]) {
      expect(overlay!.resolve({WidgetState.pressed}), Colors.transparent);
      expect(overlay.resolve({WidgetState.focused}), isNull);
    }
  });
}
