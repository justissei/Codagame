import 'dart:io';
import 'dart:math';

import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/exam.dart';
import 'package:kodelima/logic/rewards.dart';
import 'package:kodelima/logic/stickers.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/chromium.dart';

void main() {
  test('all content loads and validates', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    expect(course.chapters, hasLength(3));
    for (final chapter in course.chapters) {
      expect(Reward.of(chapter.id), isNotNull, reason: chapter.id);
      expect(
        ClassSticker.values.where((s) => s.chapterId == chapter.id),
        hasLength(2),
        reason: chapter.id,
      );
    }
    // Beranda still follows every class; only the first roadmap can open.
    expect(course.roadmaps.first.chapters, course.chapters);
    // An announced class is on the way in the roadmap too.
    expect([
      for (final s in course.roadmaps.first.sections) ...s.soon,
    ], course.soon);
    expect([for (final c in course.chapters) c.lessons.length], [13, 10, 12]);
    for (final chapter in course.chapters) {
      expect(chapter.lessons.last.isProject, isTrue, reason: chapter.id);
      expect(chapter.lessons.where((l) => l.isProject), hasLength(1));
    }
    expect(course.lessons.first.id, 'html-basics/01-what-is-html');
  });

  test('the last tier can be reached without a double XP', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final xp = course.lessons.fold(0, (sum, l) => sum + l.xp);
    expect(xp, greaterThanOrEqualTo(xpForLevel(Tier.values.last.level)));
  });

  test('every class has a full exam, spread over its lessons', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    for (final chapter in course.chapters) {
      final lessons = chapter.lessons.length - 1;
      for (var seed = 0; seed < 200; seed++) {
        final drawn = drawExam(chapter, Random(seed));
        expect(drawn.toSet(), hasLength(examSize), reason: chapter.id);
        expect(drawn.where((q) => q.exercise.checks.isNotEmpty), hasLength(4));
        expect(drawn.where((q) => q.lesson.isProject), isEmpty);
        expect(
          drawn.map((q) => q.lesson).toSet().length,
          greaterThanOrEqualTo(min(lessons, examSize) - 2),
          reason: '${chapter.id} $seed',
        );
      }
      expect(drawExam(chapter, Random(1)), isNot(drawExam(chapter, Random(2))));
    }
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

  test('every step has its own id, and hints do not hold the answer', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    for (final lesson in course.lessons) {
      final questions = [...lesson.steps.whereType<Exercise>()];
      expect(
        questions.map((q) => q.id).toSet(),
        hasLength(questions.length),
        reason: lesson.id,
      );
      for (final q in questions.whereType<MultipleChoiceStep>()) {
        final answer = q.choices.firstWhere((c) => c.id == q.answerId).text;
        expect(
          q.hints.where((h) => h.contains(answer) && answer.length > 3),
          isEmpty,
          reason: '${lesson.id} ${q.id}',
        );
      }
    }
  });

  test('examples with a result run without errors', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final chromium = await Chromium.start();
    addTearDown(chromium.stop);
    for (final lesson in course.lessons) {
      for (final step in lesson.steps.whereType<ExplainStep>()) {
        if (step.program case final program?) {
          final result = await chromium.run(SandboxJob(program));
          expect(result.report.allPassed, isTrue, reason: lesson.id);
          expect(
            result.console.where((l) => l.isError),
            isEmpty,
            reason: '${lesson.id}: ${step.code}',
          );
        }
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

  test('other right answers pass, tempting wrong ones do not', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final chromium = await Chromium.start();
    addTearDown(chromium.stop);
    // Each case changes the model solution of the lesson's last question.
    Future<void> verdict(
      String lessonId,
      bool passes,
      String Function(String solution) change,
    ) async {
      final lesson = course.lessons.firstWhere((l) => l.id == lessonId);
      final step = lesson.steps.whereType<CodeEditStep>().last;
      final code = change(step.solution);
      expect(code, isNot(step.solution), reason: '$lessonId: nothing changed');
      final result = await chromium.run(
        SandboxJob(step.programFor([code]), checks: step.checks),
      );
      expect(result.report.allPassed, passes, reason: '$lessonId\n$code');
    }

    const skeleton = 'html-basics/11-page-skeleton';
    await verdict(
      skeleton,
      false,
      (s) => s.replaceFirst('</title>', '</title>\n  <p>Halo</p>'),
    );

    const profile = 'html-basics/project';
    await verdict(
      profile,
      true,
      (s) => s.replaceAll('<ul>', '<ol>').replaceAll('</ul>', '</ol>'),
    );
    await verdict(
      profile,
      false,
      (s) => s.replaceAll('<ul>', '').replaceAll('</ul>', ''),
    );
    await verdict(profile, false, (s) => s.replaceFirst('Bersepeda', ''));
    await verdict(profile, false, (s) => s.replaceFirst('Hobiku', ''));
    await verdict(
      profile,
      true,
      (s) => s.replaceFirst('<main>', '<main><p><img src="kopi.svg"></p>'),
    );

    await verdict(
      'css-basics/02-colors',
      false,
      (s) => s.replaceFirst('#e8f5e9', 'white'),
    );
    for (final id in ['05-padding-and-border', '06-margin']) {
      await verdict(
        'css-basics/$id',
        false,
        (s) => s.replaceFirst('padding:', 'padding-top:'),
      );
    }
    const screens = 'css-basics/09-fit-every-screen';
    await verdict(
      screens,
      false,
      (s) => s.replaceFirst('margin: 0 auto', 'margin-left: auto'),
    );
    await verdict(
      screens,
      true,
      (s) => s.replaceFirst('margin: 0 auto', 'margin: 20px auto'),
    );
    await verdict(
      'css-basics/project',
      false,
      (s) => s.replaceFirst('Digiling tiap pagi', ''),
    );

    const js = 'js-basics';
    await verdict(
      '$js/03-text-and-numbers',
      false,
      (_) => 'const nama = "Budi";\nconsole.log("Halo, Budi!");',
    );
    await verdict(
      '$js/03-text-and-numbers',
      true,
      (_) => 'const nama = "Budi";\nconsole.log(`Halo, \${nama}!`);',
    );
    await verdict(
      '$js/04-conditions',
      false,
      (_) => 'const suhu = 35;\nconsole.log("Panas");',
    );
    await verdict(
      '$js/06-arrays',
      false,
      (_) => 'console.log("Senin");\nconsole.log(3);',
    );
    await verdict(
      '$js/07-loops',
      false,
      (s) => s.replaceFirst(
        RegExp(r'for [\s\S]*'),
        'console.log("Hai, Sari");\nconsole.log("Hai, Joko");\n'
        'console.log("Hai, Lia");',
      ),
    );

    const todo = '$js/project';
    await verdict(
      todo,
      false,
      (s) => s.replaceFirst('tugas.remove()', 'daftar.lastChild.remove()'),
    );
    await verdict(
      todo,
      false,
      (s) => s.replaceFirst('tugas.remove()', 'daftar.innerHTML = ""'),
    );
    await verdict(
      todo,
      false,
      (s) => s.replaceFirst('isian.value !== ""', 'true'),
    );
  });
}
