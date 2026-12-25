import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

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

/// Like [chapterStatus], but a class to pick tells its size before it starts.
String classStatus(Chapter c, Set<String> done) =>
    c.lessons.isEmpty || c.lessons.any((l) => done.contains(l.id))
    ? chapterStatus(c, done)
    : '${c.lessons.length} pelajaran';

/// How much of the class is done, from 0 to 1.
double progressOf(Chapter c, Set<String> done) => c.lessons.isEmpty
    ? 0
    : c.lessons.where((l) => done.contains(l.id)).length / c.lessons.length;

/// Just added, and not studied yet.
bool isNewClass(Course course, Chapter c, ProgressStore progress) =>
    course.added.contains(c) &&
    !progress.recent.contains('class/${c.id}') &&
    progressOf(c, progress.done) == 0;

/// Whether a new class was added since Kelas was last open.
bool unseenClass(Course course, ProgressStore progress) => course.added.any(
  (c) =>
      isNewClass(course, c, progress) && !progress.seenClasses.contains(c.id),
);

/// Whether Hadiah has something to open or start.
bool rewardWaits(Course course, ProgressStore progress) =>
    nextBoost(progress) != null ||
    course.chapters.any((c) => boxStateOf(c, progress) == BoxState.ready);

/// Opens the class with this id, or the announced one with this title. The
/// icon grows out of the card that has [classTag] of the same [from].
void openClass(BuildContext context, String id, {required String from}) =>
    context.push(
      Uri(
        pathSegments: ['', 'class', id],
        queryParameters: from == 'path' ? {'from': from} : null,
      ).toString(),
      extra: classTag(id, from: from),
    );

/// Tabs show the same classes, so each needs a tag of its own.
String classTag(String id, {required String from}) => '$from/$id';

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

/// The roadmap picked in Jalur, null before that or when it is gone.
Roadmap? chosenRoadmap(Course c, ProgressStore progress) => c.roadmaps
    .where((r) => r.title == progress.roadmap && r.chapters.isNotEmpty)
    .firstOrNull;

/// The roadmap to follow; the first one until the learner picks.
Roadmap roadmapOf(Course c, ProgressStore progress) =>
    chosenRoadmap(c, progress) ?? c.roadmaps.first;

/// The address of a lesson. [byClass] when it was opened from its class
/// instead of the roadmap, which decides what "Terakhir dipelajari" shows.
String lessonUrl(
  String id, {
  bool byClass = false,
  bool done = false,
  bool repeat = false,
}) {
  final query = [if (repeat) 'repeat=1', if (byClass) 'from=class'].join('&');
  return '/lesson/$id${done ? '/done' : ''}${query.isEmpty ? '' : '?$query'}';
}

/// What [ProgressStore.visited] remembers for a lesson of class [chapterId].
String placeOf(
  Course c,
  ProgressStore progress,
  String chapterId, {
  required bool byClass,
}) => byClass ? 'class/$chapterId' : 'roadmap/${roadmapOf(c, progress).title}';

/// The roadmaps and classes studied last. Someone with progress from before
/// this was remembered starts with their roadmap.
List<Object> recentPlaces(Course c, ProgressStore progress) => [
  for (final place in progress.recent)
    ?c.roadmaps.where((r) => place == 'roadmap/${r.title}').firstOrNull ??
        c.chapters.where((ch) => place == 'class/${ch.id}').firstOrNull,
  if (progress.recent.isEmpty && progress.done.isNotEmpty)
    roadmapOf(c, progress),
];
