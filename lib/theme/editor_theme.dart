import 'package:material_ui/material_ui.dart';

import '../logic/rewards.dart';
import 'palette.dart';

/// [base] with the code editor's colours from a reward; unchanged for null.
ThemeData editorTheme(ThemeData base, Reward? reward) {
  if (reward == null) return base;
  return base.copyWith(
    // Named one by one: MaterialApp has already set the first two from the
    // app's primary colour, so changing that here only reaches the handles.
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: reward.accent,
      selectionColor: reward.accent.withValues(alpha: 0.4),
      selectionHandleColor: reward.accent,
    ),
    extensions: [
      base.extension<Palette>()!.copyWith(
        surface: reward.surface,
        ink: reward.ink,
        inkMuted: reward.inkMuted,
        action: reward.accent,
      ),
    ],
  );
}
