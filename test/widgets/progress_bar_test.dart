import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/progress_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('bar and number climb together, and are read out at once', (
    tester,
  ) async {
    Future<void> show(int done, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(Palette.light, Brightness.light),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: Scaffold(
                body: Column(
                  children: [
                    ProgressBar(done / 10),
                    CountUp(done, (n) => '$n dari 10'),
                  ],
                ),
              ),
            ),
          ),
        );
    double bar() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;

    await show(8);
    expect(find.text('0 dari 10'), findsOneWidget);
    expect(find.bySemanticsLabel('8 dari 10'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(bar(), 0.8);
    expect(find.text('8 dari 10'), findsOneWidget);

    await show(9);
    await tester.pump(const Duration(milliseconds: 50));
    expect(bar(), inExclusiveRange(0.8, 0.9), reason: 'from the last value');
    await show(10, reduceMotion: true);
    await tester.pump();
    expect(bar(), 1);
  });
}
