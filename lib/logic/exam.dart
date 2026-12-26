import 'dart:math';

import 'content.dart';

const examSize = 10;
const passMark = 8;

/// How many of the questions are answered with code that runs.
const _running = 4;

typedef ExamQuestion = ({Lesson lesson, Exercise exercise});

/// Draws the exam of a class from its lessons, spread over as many of them as
/// possible and in their order. The mini project stays out.
List<ExamQuestion> drawExam(Chapter chapter, Random random) {
  final lessons = chapter.lessons.where((l) => !l.isProject).toList();
  final pool = [
    for (final lesson in lessons)
      for (final exercise in lesson.steps.whereType<Exercise>())
        (lesson: lesson, exercise: exercise),
  ]..shuffle(random);
  final drawn = <ExamQuestion>[];
  int uses(ExamQuestion q) => drawn.where((d) => d.lesson == q.lesson).length;

  // The running ones first: fewer lessons have them.
  for (final (count, runs) in [
    (_running, true),
    (examSize - _running, false),
  ]) {
    for (var i = 0; i < count; i++) {
      final left = pool.where(
        (q) => q.exercise.checks.isNotEmpty == runs && !drawn.contains(q),
      );
      if (left.isEmpty) break;
      drawn.add(left.reduce((a, b) => uses(b) < uses(a) ? b : a));
    }
  }
  return drawn..sort(
    (a, b) => lessons.indexOf(a.lesson).compareTo(lessons.indexOf(b.lesson)),
  );
}
