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
    required this.progress,
    required this.terracotta,
    required this.action,
    required this.onAction,
    required this.success,
    required this.error,
    required this.danger,
    required this.onDanger,
    required this.flame,
    required this.ice,
  });

  final Color ground;
  final Color surface;
  final Color ink;
  final Color inkMuted;
  final Color tileSage;
  final Color tileOchre;
  final Color tileEmpty;

  /// The filled part of a bar, on [tileEmpty].
  final Color progress;
  final Color terracotta;
  final Color action;
  final Color onAction;
  final Color success;
  final Color error;

  /// Fill of a button that takes something away, and its text.
  final Color danger;
  final Color onDanger;

  /// The streak icon on Beranda: alive, and saved by a freeze.
  final Color flame;
  final Color ice;

  static const light = Palette(
    ground: Color(0xFFE8ECE4),
    surface: Color(0xFFF6F7F2),
    ink: Color(0xFF26332D),
    inkMuted: Color(0xFF5D6B63),
    tileSage: Color(0xFF7E9A84),
    tileOchre: Color(0xFFC9A15A),
    tileEmpty: Color(0xFFDCE1D7),
    progress: Color(0xFF638069),
    terracotta: Color(0xFFB5654A),
    action: Color(0xFF9E553C),
    onAction: Color(0xFFFFFFFF),
    success: Color(0xFF3D6B4A),
    error: Color(0xFFA23E2C),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    flame: Color(0xFFC2410C),
    ice: Color(0xFF2B6F97),
  );

  static const dark = Palette(
    ground: Color(0xFF1C2420),
    surface: Color(0xFF252E29),
    ink: Color(0xFFE3E8E0),
    inkMuted: Color(0xFFA9B5AE),
    tileSage: Color(0xFF7E9A84),
    tileOchre: Color(0xFFC9A15A),
    tileEmpty: Color(0xFF303A34),
    progress: Color(0xFF7E9A84),
    terracotta: Color(0xFFD98A6E),
    action: Color(0xFFD98A6E),
    onAction: Color(0xFF1C2420),
    success: Color(0xFF9CC9A7),
    error: Color(0xFFEE9A85),
    danger: Color(0xFFC62828),
    onDanger: Color(0xFFFFFFFF),
    flame: Color(0xFFFF8A4C),
    ice: Color(0xFF8CC8E8),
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
    Color? progress,
    Color? terracotta,
    Color? action,
    Color? onAction,
    Color? success,
    Color? error,
    Color? danger,
    Color? onDanger,
    Color? flame,
    Color? ice,
  }) => Palette(
    ground: ground ?? this.ground,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    inkMuted: inkMuted ?? this.inkMuted,
    tileSage: tileSage ?? this.tileSage,
    tileOchre: tileOchre ?? this.tileOchre,
    tileEmpty: tileEmpty ?? this.tileEmpty,
    progress: progress ?? this.progress,
    terracotta: terracotta ?? this.terracotta,
    action: action ?? this.action,
    onAction: onAction ?? this.onAction,
    success: success ?? this.success,
    error: error ?? this.error,
    danger: danger ?? this.danger,
    onDanger: onDanger ?? this.onDanger,
    flame: flame ?? this.flame,
    ice: ice ?? this.ice,
  );

  // No themed colour animation is needed, so switch at the midpoint.
  @override
  Palette lerp(Palette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
