import 'package:kodelima/logic/editor_look.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/contrast.dart';

void main() {
  for (final (name, p) in [('light', Palette.light), ('dark', Palette.dark)]) {
    test('$name palette meets WCAG AA', () {
      expect(contrast(p.ink, p.ground), greaterThanOrEqualTo(4.5));
      expect(contrast(p.ink, p.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(p.inkMuted, p.ground), greaterThanOrEqualTo(4.5));
      expect(contrast(p.inkMuted, p.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(p.onAction, p.action), greaterThanOrEqualTo(4.5));
      expect(contrast(p.onDanger, p.danger), greaterThanOrEqualTo(4.5));
      for (final c in [p.terracotta, p.flame, p.ice]) {
        expect(contrast(c, p.surface), greaterThanOrEqualTo(3.0));
      }
      expect(contrast(p.progress, p.tileEmpty), greaterThanOrEqualTo(3.0));
      for (final c in [p.success, p.error]) {
        expect(contrast(c, p.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c, p.ground), greaterThanOrEqualTo(4.5));
      }
    });
  }

  for (final r in EditorLook.values) {
    test('editor theme ${r.themeName} meets WCAG AA', () {
      expect(contrast(r.ink, r.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(r.inkMuted, r.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(r.accent, r.surface), greaterThanOrEqualTo(3.0));
    });
  }

  test('light text-button colour (action) is AA on ground and surface', () {
    final p = Palette.light;
    expect(contrast(p.action, p.ground), greaterThanOrEqualTo(4.5));
    expect(contrast(p.action, p.surface), greaterThanOrEqualTo(4.5));
  });

  test('buildTheme uses Lexend and no elevation', () {
    final t = buildTheme(Palette.light, Brightness.light);
    expect(t.textTheme.bodyMedium!.fontFamily, 'Lexend');
    expect(t.textTheme.bodyMedium!.fontSize, 16);
    expect(t.extension<Palette>(), Palette.light);
    expect(t.scaffoldBackgroundColor, Palette.light.ground);
    expect(t.navigationBarTheme.elevation, 0);
    final textShape = t.textButtonTheme.style!.shape!.resolve({});
    expect(
      textShape,
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      reason: 'no pill-shaped text buttons',
    );
    expect(
      t.filledButtonTheme.style!.textStyle!.resolve({})!.fontFamily,
      'Lexend',
    );
    expect(
      t.navigationBarTheme.labelTextStyle!.resolve({})!.fontFamily,
      'Lexend',
    );
  });
}
