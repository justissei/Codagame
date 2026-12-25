import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/settings_account_screen.dart';
import 'package:kodelima/theme/motion.dart';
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

  testWidgets('a pressed button shrinks and springs back', (tester) async {
    await pumpApp(tester, '/');
    final button = find.widgetWithText(FilledButton, 'Lanjutkan pelajaran');
    double scale() => tester
        .widget<AnimatedScale>(
          find
              .descendant(of: button, matching: find.byType(AnimatedScale))
              .first,
        )
        .scale;
    expect(scale(), 1);
    final finger = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 200));
    expect(scale(), 0.96);
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(scale(), 1);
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
}
