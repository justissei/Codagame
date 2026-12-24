import 'dart:io';

import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/rewards.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/chromium.dart';

void main() {
  test('all content loads and validates', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    expect(course.chapters, hasLength(3));
    for (final chapter in course.chapters) {
      expect(Reward.of(chapter.id), isNotNull, reason: chapter.id);
    }
    // Beranda still follows every class; only the first roadmap can open.
    expect(course.roadmaps.first.chapters, course.chapters);
    expect(course.lessons, hasLength(3));
    expect(course.lessons.first.id, 'html-basics/01-what-is-html');
  });

  test('course has every exercise kind', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final steps = [for (final l in course.lessons) ...l.steps];
    expect(steps.whereType<MultipleChoiceStep>(), isNotEmpty);
    expect(steps.whereType<ParsonsStep>(), isNotEmpty);
    expect(steps.whereType<FillBlankStep>(), isNotEmpty);
    expect(steps.whereType<CodeEditStep>(), isNotEmpty);
  });

  test('no em dash in content', () {
    for (final f in Directory('content').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.json')) {
        expect(
          f.readAsStringSync().contains('\u2014'),
          isFalse,
          reason: f.path,
        );
      }
    }
  });

  test('solutions pass their checks and wrong code does not', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final chromium = await Chromium.start();
    addTearDown(chromium.stop);
    var ran = 0;
    for (final lesson in course.lessons) {
      for (final step in lesson.steps.whereType<Exercise>()) {
        if (step.checks.isEmpty) continue;
        ran++;
        final where = '${lesson.id} ${step.id}';
        Future<bool> passes(List<String> answer) async {
          final job = SandboxJob(step.programFor(answer)!, checks: step.checks);
          return (await chromium.run(job)).report.allPassed;
        }

        switch (step) {
          case CodeEditStep(:final solution, :final starter):
            expect(await passes([solution]), isTrue, reason: where);
            expect(await passes([starter]), isFalse, reason: '$where starter');
          case FillBlankStep(:final solution, :final tokens):
            expect(await passes(solution), isTrue, reason: where);
            // Filling every blank with one wrong token must fail somewhere.
            final wrong = [
              for (final t in tokens)
                if (!solution.every((s) => s == t))
                  await passes(List.filled(solution.length, t)),
            ];
            expect(wrong, contains(false), reason: '$where wrong fills');
          default:
            fail('$where has checks but no solution to run');
        }
      }
    }
    expect(ran, greaterThan(0));
  });
}
