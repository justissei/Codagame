import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

void main() {
  setUpAll(() async {
    // The test font is much wider than the real one.
    final font = FontLoader('LexendForShell');
    for (final weight in ['Medium', 'SemiBold']) {
      final bytes = File('assets/fonts/Lexend-$weight.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
  });

  for (final bold in [false, true]) {
    testWidgets('"Pengaturan" fits a 360 phone, bold text: $bold', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(boldText: bold);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.view.reset);
      final progress = await testStore();
      final theme = buildTheme(Palette.light, Brightness.light);
      final nav = theme.navigationBarTheme;
      final label = nav.labelTextStyle!.resolve({WidgetState.selected})!;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.copyWith(
            navigationBarTheme: nav.copyWith(
              labelTextStyle: WidgetStatePropertyAll(
                label.copyWith(fontFamily: 'LexendForShell'),
              ),
            ),
          ),
          home: AppShell(
            location: '/settings',
            course: testCourse(),
            progress: progress,
            child: const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final name = tester.getRect(find.text('Pengaturan'));
      final pill = tester.getRect(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byType(DecoratedBox),
        ),
      );
      final icon = tester.getRect(find.byIcon(Icons.person));
      expect((pill.center - icon.center).distance, lessThan(1));
      expect(name.top, greaterThanOrEqualTo(pill.bottom));
      expect(360 - name.right, greaterThanOrEqualTo(3));
      expect(name.height, lessThan(24), reason: 'one line');
    });
  }
}
