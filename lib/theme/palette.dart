import 'package:material_ui/material_ui.dart';

/// Lantai tegel colour tokens. Widgets read colours only from here.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.ground,
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.tileSage,
    required this.tileOchre,
    required this.tileEmpty,
    required this.terracotta,
    required this.action,
    required this.onAction,
  });

  final Color ground;
  final Color surface;
  final Color ink;
  final Color inkMuted;
  final Color tileSage;
  final Color tileOchre;
  final Color tileEmpty;
  final Color terracotta;
  final Color action;
  final Color onAction;

  static const light = Palette(
    ground: Color(0xFFE8ECE4),
    surface: Color(0xFFF6F7F2),
    ink: Color(0xFF26332D),
    inkMuted: Color(0xFF5D6B63),
    tileSage: Color(0xFF7E9A84),
    tileOchre: Color(0xFFC9A15A),
    tileEmpty: Color(0xFFDCE1D7),
    terracotta: Color(0xFFB5654A),
    action: Color(0xFF9E553C),
    onAction: Color(0xFFFFFFFF),
  );

  static const dark = Palette(
    ground: Color(0xFF1C2420),
    surface: Color(0xFF252E29),
    ink: Color(0xFFE3E8E0),
    inkMuted: Color(0xFFA9B5AE),
    tileSage: Color(0xFF7E9A84),
    tileOchre: Color(0xFFC9A15A),
    tileEmpty: Color(0xFF303A34),
    terracotta: Color(0xFFD98A6E),
    action: Color(0xFFD98A6E),
    onAction: Color(0xFF1C2420),
  );

  @override
  Palette copyWith({
    Color? ground,
    Color? surface,
    Color? ink,
    Color? inkMuted,
    Color? tileSage,
    Color? tileOchre,
    Color? tileEmpty,
    Color? terracotta,
    Color? action,
    Color? onAction,
  }) => Palette(
    ground: ground ?? this.ground,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    inkMuted: inkMuted ?? this.inkMuted,
    tileSage: tileSage ?? this.tileSage,
    tileOchre: tileOchre ?? this.tileOchre,
    tileEmpty: tileEmpty ?? this.tileEmpty,
    terracotta: terracotta ?? this.terracotta,
    action: action ?? this.action,
    onAction: onAction ?? this.onAction,
  );

  // No themed colour animation is needed, so switch at the midpoint.
  @override
  Palette lerp(Palette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
