import 'dart:ui';

import '../store/progress_store.dart';
import 'content.dart';

/// What a chapter's reward box holds: a colour theme for the code editor and
/// a tile sticker for the chapter. Fixed, never random, never for sale.
enum Reward {
  html(
    chapterId: 'html-basics',
    themeName: 'Kebun malam',
    stickerName: 'Kurung siku',
    surface: Color(0xFF17332A),
    ink: Color(0xFFD6EBD9),
    inkMuted: Color(0xFF8FB3A0),
    accent: Color(0xFFE0B565),
  ),
  css(
    chapterId: 'css-basics',
    themeName: 'Bata',
    stickerName: 'Lapis warna',
    surface: Color(0xFF3A211A),
    ink: Color(0xFFF5E6D3),
    inkMuted: Color(0xFFC9A893),
    accent: Color(0xFFE59A7C),
  ),
  js(
    chapterId: 'js-basics',
    themeName: 'Arang',
    stickerName: 'Saklar',
    surface: Color(0xFF17150F),
    ink: Color(0xFFF0CF8E),
    inkMuted: Color(0xFFA89A7C),
    accent: Color(0xFFE0B565),
  );

  const Reward({
    required this.chapterId,
    required this.themeName,
    required this.stickerName,
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.accent,
  });

  /// Also the reward's id on the server.
  final String chapterId;
  final String themeName;
  final String stickerName;

  /// The editor's colours, the same in light and dark mode.
  final Color surface;
  final Color ink;
  final Color inkMuted;

  /// The cursor, the selection and the focus border.
  final Color accent;

  static Reward? of(String? chapterId) =>
      values.where((r) => r.chapterId == chapterId).firstOrNull;
}

/// Tile stickers for the longest streak ever reached. Worked out from the
/// synced activity, so they stay when a streak breaks.
enum StreakSticker {
  week(7, 'Seminggu'),
  month(30, 'Sebulan'),
  hundred(100, 'Seratus hari');

  const StreakSticker(this.days, this.stickerName);

  final int days;
  final String stickerName;
}

enum BoxState { locked, ready, opened }

/// Null when the chapter has no box: no lessons yet, or no reward made for it.
BoxState? boxStateOf(Chapter chapter, ProgressStore progress) {
  if (chapter.lessons.isEmpty || Reward.of(chapter.id) == null) return null;
  // An opened box stays open when the chapter gets new lessons later.
  if (progress.openedBoxes.contains(chapter.id)) return BoxState.opened;
  return chapter.lessons.every((l) => progress.isDone(l.id))
      ? BoxState.ready
      : BoxState.locked;
}
