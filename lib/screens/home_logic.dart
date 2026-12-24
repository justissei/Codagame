import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/streak.dart';
import '../store/progress_store.dart';

String chapterStatus(Chapter c, Set<String> done) {
  if (c.lessons.isEmpty) return 'Segera hadir';
  final n = c.lessons.where((l) => done.contains(l.id)).length;
  if (n == 0) return 'Belum mulai';
  if (n == c.lessons.length) return 'Selesai';
  return '$n dari ${c.lessons.length} selesai';
}

/// The first lesson not done yet, null when all are.
Lesson? nextLesson(Course c, Set<String> done) =>
    c.lessons.where((l) => !done.contains(l.id)).firstOrNull;

/// The chapter being studied: the next lesson's, or the last with lessons.
Chapter currentChapter(Course c, Set<String> done) {
  final next = nextLesson(c, done);
  return next != null
      ? c.chapterOf(next)
      : c.chapters.lastWhere((chapter) => chapter.lessons.isNotEmpty);
}

int totalXp(Course c, ProgressStore progress) => c.lessons
    .where((l) => progress.isDone(l.id))
    .fold(0, (sum, l) => sum + xpFor(l, progress));

String goalStatus(ProgressStore progress) => progress.goalMet
    ? 'Target hari ini tercapai'
    : 'Target hari ini: ${progress.doneToday} dari ${progress.goal} pelajaran';

/// How long the sticker's double XP can still be started; null when it can't.
String? readyBoost(StreakSticker s, ProgressStore progress) =>
    switch (s.lastDay(progress)?.difference(dayOf(progress.now)).inDays) {
      null => null,
      0 => '${s.boostName}, berlaku sampai hari ini',
      1 => '${s.boostName}, berlaku sampai besok',
      final left => '${s.boostName}, berlaku $left hari lagi',
    };

/// The double XP that can be started. Never more than one: the streaks that
/// earn them are weeks apart, and each can only be started for a few days.
String? nextBoost(ProgressStore progress) => StreakSticker.values
    .map((s) => readyBoost(s, progress))
    .nonNulls
    .firstOrNull;
