import 'package:material_ui/material_ui.dart';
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

/// Whether Koleksi has something to open or start.
bool rewardWaits(Course course, ProgressStore progress) =>
    nextBoost(progress) != null ||
    course.chapters.any((c) => boxStateOf(c, progress) == BoxState.ready);

/// Opens the class with this id, or the announced one with this title. The
/// icon grows out of the card that has [classTag] of the same [from].
void openClass(BuildContext context, String id, {required String from}) =>
    context.push(
      classUrl(id, from: from),
      extra: classTag(id, from: from),
    );

String classUrl(String id, {required String from}) => Uri(
  pathSegments: ['', 'class', id],
  queryParameters: from == 'path' ? {'from': from} : null,
).toString();

/// What finishing the whole class brought.
String classDoneUrl(String id, {required bool byClass}) =>
    '/class/$id/done${byClass ? '?from=class' : ''}';

bool isFinished(Chapter chapter, ProgressStore progress) =>
    chapter.lessons.isNotEmpty &&
    chapter.lessons.every((l) => progress.isDone(l.id));

/// Tabs show the same classes, so each needs a tag of its own.
String classTag(String id, {required String from}) => '$from/$id';

/// The first lesson not done yet, null when all are. Those of a class passed by
/// exam come last.
Lesson? nextLesson(Course c, ProgressStore progress) {
  final left = c.lessons.where((l) => !progress.isDone(l.id));
  return left
          .where((l) => !progress.skipped.contains(c.chapterOf(l).id))
          .firstOrNull ??
      left.firstOrNull;
}

/// The chapter being studied: the next lesson's, or the last with lessons.
Chapter currentChapter(Course c, ProgressStore progress) {
  final next = nextLesson(c, progress);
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

/// The first lesson still to do in the classes before [chapter] on the
/// roadmap; null for a class that is not on it.
Lesson? _missingBefore(Course c, ProgressStore progress, Chapter chapter) {
  final road = roadmapOf(c, progress).chapters;
  return [
    if (road.contains(chapter))
      for (final earlier in road.takeWhile((other) => other != chapter))
        if (!progress.skipped.contains(earlier.id)) ...earlier.lessons,
  ].where((l) => !progress.isDone(l.id)).firstOrNull;
}

/// The lesson that has to be done before [lesson] opens; null when it is open.
/// Lessons open one by one, and a finished one never locks again. On the
/// roadmap a class also waits for the ones before it.
Lesson? lessonLock(
  Course c,
  ProgressStore progress,
  Lesson lesson, {
  required bool byClass,
}) {
  final chapter = c.chapterOf(lesson);
  if (progress.isDone(lesson.id) || progress.skipped.contains(chapter.id)) {
    return null;
  }
  final first = chapter.lessons.first;
  final gap = chapter.lessons
      .takeWhile((l) => l != lesson)
      .where((l) => !progress.isDone(l.id))
      .firstOrNull;
  return !byClass && (lesson == first || gap == first)
      ? _missingBefore(c, progress, chapter) ?? gap
      : gap;
}

/// What to offer after [lesson]: the one that follows, unless it is locked or
/// in a class passed by exam.
Lesson? lessonAfter(
  Course c,
  ProgressStore progress,
  Lesson lesson, {
  required bool byClass,
}) {
  var next = c.nextAfter(lesson.id);
  if (next == null) return null;
  final chapter = c.chapterOf(next);
  if (chapter != c.chapterOf(lesson) && progress.skipped.contains(chapter.id)) {
    next = nextLesson(c, progress);
  }
  return next == null
      ? null
      : lessonLock(c, progress, next, byClass: byClass) ?? next;
}

/// The class to finish before [chapter] opens on the roadmap; null when it is
/// open, also because it was begun from Kelas.
Chapter? classLock(Course c, ProgressStore progress, Chapter chapter) {
  final first = chapter.lessons.firstOrNull;
  final lock = first == null
      ? null
      : lessonLock(c, progress, first, byClass: false);
  return lock == null ? null : c.chapterOf(lock);
}

/// Whether the learner may take the exam of [chapter]: on the roadmap, when it
/// is that class's turn and there is something left to skip.
bool examOpen(Course c, ProgressStore progress, Chapter chapter) =>
    roadmapOf(c, progress).chapters.contains(chapter) &&
    !progress.skipped.contains(chapter.id) &&
    chapter.lessons.any((l) => !progress.isDone(l.id)) &&
    _missingBefore(c, progress, chapter) == null;

String classLockText(Chapter lock) =>
    'Selesaikan kelas ${lock.title} dulu, atau lulus ujiannya.';

/// The address of a lesson. [byClass] when it was opened from its class
/// instead of the roadmap, which decides what is locked.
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

/// The finished lesson that was left alone the longest, to go over again.
Lesson? oldestLesson(Course c, ProgressStore progress) {
  final last = <String, DateTime>{};
  for (final a in progress.activity) {
    final before = last[a.lessonId];
    if (before == null || a.day.isAfter(before)) last[a.lessonId] = a.day;
  }
  DateTime touched(Lesson l) => last[l.id] ?? dayOf(progress.finishedAt(l.id)!);
  return c.lessons
      .where((l) => progress.isDone(l.id))
      .fold(
        null,
        (oldest, l) =>
            oldest == null || touched(l).isBefore(touched(oldest)) ? l : oldest,
      );
}

/// What this week brought, repeats included in the lessons but not in the XP.
({int lessons, int xp}) weekResult(Course c, ProgressStore progress) {
  final today = dayOf(progress.now);
  final monday = today.subtract(Duration(days: today.weekday - 1));
  // A clock that was set ahead leaves days that have not come yet.
  bool inWeek(DateTime day) => !day.isBefore(monday) && !day.isAfter(today);
  return (
    lessons: progress.activity.where((a) => inWeek(a.day)).length,
    xp: c.lessons
        .where(
          (l) => switch (progress.finishedAt(l.id)) {
            null => false,
            final at => inWeek(dayOf(at)),
          },
        )
        .fold(0, (sum, l) => sum + xpFor(l, progress)),
  );
}

/// The one thing worth telling on Beranda, the most pressing first; null when
/// there is none. [isTab] when [url] is in the bottom menu.
({IconData icon, String text, String url, bool isTab})? homeNews(
  Course c,
  ProgressStore progress,
) {
  if (nextBoost(progress) case final boost?) {
    return (
      icon: Icons.bolt_outlined,
      text: boost,
      url: '/rewards',
      isTab: true,
    );
  }
  for (final chapter in c.chapters) {
    if (boxStateOf(chapter, progress) == BoxState.ready) {
      return (
        icon: Icons.redeem_outlined,
        text: 'Kotak ${chapter.title} siap dibuka',
        url: '/reward/${chapter.id}',
        isTab: false,
      );
    }
  }
  final added = c.added
      .where((chapter) => isNewClass(c, chapter, progress))
      .firstOrNull;
  return added == null
      ? null
      : (
          icon: Icons.menu_book_outlined,
          text: 'Kelas baru: ${added.title}',
          url: classUrl(added.id, from: 'home'),
          isTab: false,
        );
}
