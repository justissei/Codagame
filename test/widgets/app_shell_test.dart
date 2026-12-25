import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/app_shell.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    // The test font is much wider than the real one.
    final bytes = File('assets/fonts/Lexend-Medium.ttf').readAsBytesSync();
    final font = FontLoader('LexendForShell')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await font.load();
  });

  testWidgets('"Pengaturan" fits a 360 phone and stays off its edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
        home: const AppShell(location: '/settings', child: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();
    final name = tester.getRect(find.text('Pengaturan'));
    expect(360 - name.right, greaterThanOrEqualTo(4));
    expect(name.height, lessThan(24), reason: 'one line');
  });
}
