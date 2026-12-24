import 'package:material_ui/material_ui.dart';

import '../logic/rewards.dart';
import 'palette.dart';

/// [base] with the code editor's colours from a reward; unchanged for null.
ThemeData editorTheme(ThemeData base, Reward? reward) {
  if (reward == null) return base;
  return base.copyWith(
    // The cursor and the selection follow the primary colour.
    colorScheme: base.colorScheme.copyWith(primary: reward.accent),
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
