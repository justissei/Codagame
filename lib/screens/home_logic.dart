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

/// The double XP that expires first; null while one runs, as no other can start.
String? nextBoost(ProgressStore progress) {
  if (StreakSticker.values.any((s) => s.runsUntil(progress) != null)) {
    return null;
  }
  final ready = [
    for (final s in StreakSticker.values)
      if (s.lastDay(progress) case final last?) (s, last),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return ready.isEmpty ? null : readyBoost(ready.first.$1, progress);
}
