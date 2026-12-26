import 'dart:ui';

import '../store/progress_store.dart';
import 'content.dart';
import 'editor_look.dart';
import 'streak.dart';

/// What a chapter's reward box holds besides a streak freeze: a colour theme
/// for the code editor and a tile sticker for the chapter. Fixed, never random,
/// never for sale; the shop has other themes and stickers.
enum Reward implements EditorLook {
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
  @override
  final String themeName;
  final String stickerName;

  @override
  final Color surface;
  @override
  final Color ink;
  @override
  final Color inkMuted;
  @override
  final Color accent;

  @override
  String get id => chapterId;

  static Reward? of(String? chapterId) =>
      values.where((r) => r.chapterId == chapterId).firstOrNull;
}

/// Tile stickers for the longest streak ever reached. Worked out from the
/// synced activity, so they stay when a streak breaks. Each brings one double
/// XP, to be started within [validDays] after the day it was earned.
enum StreakSticker {
  week(7, 'Seminggu', Duration(minutes: 30), 'XP dobel 30 menit', 1),
  month(30, 'Sebulan', Duration(hours: 1), 'XP dobel 1 jam', 3),
  hundred(100, 'Seratus hari', Duration(hours: 2), 'XP dobel 2 jam', 7);

  const StreakSticker(
    this.days,
    this.stickerName,
    this.boost,
    this.boostName,
    this.validDays,
  );

  final int days;
  final String stickerName;
  final Duration boost;
  final String boostName;
  final int validDays;

  /// The id under which the started double XP is saved.
  String get boostId => 'xp-$name';

  /// The last day on which its double XP can be started; null when it can't.
  DateTime? lastDay(ProgressStore progress) {
    if (progress.rewardAt(boostId) != null) return null;
    final last = progress.streakReachedOn(days)?.add(Duration(days: validDays));
    return last == null || dayOf(progress.now).isAfter(last) ? null : last;
  }

  /// When its double XP stops; null when it is not running.
  DateTime? runsUntil(ProgressStore progress) {
    final start = progress.rewardAt(boostId);
    // Another phone's clock may be ahead of this one.
    if (start == null || progress.now.isBefore(start)) return null;
    final end = start.add(boost);
    return progress.now.isBefore(end) ? end : null;
  }
}

/// Whether the lesson was first finished while a double XP ran.
bool isDoubled(String lessonId, ProgressStore progress) {
  final at = progress.finishedAt(lessonId);
  if (at == null) return false;
  return StreakSticker.values.any((s) {
    final start = progress.rewardAt(s.boostId);
    return start != null &&
        !at.isBefore(start) &&
        at.isBefore(start.add(s.boost));
  });
}

/// What the finished lesson is worth.
int xpFor(Lesson lesson, ProgressStore progress) =>
    isDoubled(lesson.id, progress) ? lesson.xp * 2 : lesson.xp;

int totalXp(Course c, ProgressStore progress) => c.lessons
    .where((l) => progress.isDone(l.id))
    .fold(0, (sum, l) => sum + xpFor(l, progress));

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
