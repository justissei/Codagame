import 'package:material_ui/material_ui.dart';

import '../logic/editor_look.dart';
import 'palette.dart';

/// [base] with the code editor's colours from [look]; unchanged for null.
ThemeData editorTheme(ThemeData base, EditorLook? look) {
  if (look == null) return base;
  return base.copyWith(
    // Named one by one: MaterialApp has already set the first two from the
    // app's primary colour, so changing that here only reaches the handles.
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: look.accent,
      selectionColor: look.accent.withValues(alpha: 0.4),
      selectionHandleColor: look.accent,
    ),
    extensions: [
      base.extension<Palette>()!.copyWith(
        surface: look.surface,
        ink: look.ink,
        inkMuted: look.inkMuted,
        action: look.accent,
      ),
    ],
  );
}
