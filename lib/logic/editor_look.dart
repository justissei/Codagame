import 'dart:ui';

import 'rewards.dart';
import 'shop.dart';

/// A colour theme for the code editor, the same in light and dark mode.
abstract interface class EditorLook {
  /// What the learner's choice is saved as.
  String get id;
  String get themeName;

  Color get surface;
  Color get ink;
  Color get inkMuted;

  /// The cursor, the selection and the focus border.
  Color get accent;

  static const List<EditorLook> values = [
    ...Reward.values,
    ...ShopTheme.values,
  ];

  /// Null for the standard editor.
  static EditorLook? of(String? id) =>
      values.where((l) => l.id == id).firstOrNull;
}

/// The editor themes in the shop.
enum ShopTheme implements EditorLook {
  laut(
    ShopItem.laut,
    surface: Color(0xFF12303D),
    ink: Color(0xFFD9ECEF),
    inkMuted: Color(0xFF8FB4C0),
    accent: Color(0xFF5FB3B3),
  ),
  senja(
    ShopItem.senja,
    surface: Color(0xFF33203A),
    ink: Color(0xFFF3E3EC),
    inkMuted: Color(0xFFC3A3BE),
    accent: Color(0xFFE8A07A),
  );

  const ShopTheme(
    this.item, {
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.accent,
  });

  final ShopItem item;
  @override
  final Color surface;
  @override
  final Color ink;
  @override
  final Color inkMuted;
  @override
  final Color accent;

  @override
  String get id => item.id;
  @override
  String get themeName => item.title;
}
