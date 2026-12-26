import 'package:kodelima/logic/access.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/home_logic.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  final course = testCourse(secondChapter: true);

  Future<bool> locked(String lesson, {Backend? backend, String? owner}) async {
    final progress = await testStore();
    if (owner != null) await progress.adopt(owner);
    final account = AccountSync(progress, backend: backend, xpOf: (_) => 0);
    return needsLogin(course, lesson, account);
  }

  test('a guest may do the whole first chapter', () async {
    for (final lesson in course.chapters.first.lessons) {
      expect(await locked(lesson.id, backend: FakeBackend()), isFalse);
    }
  });

  test('a guest needs an account from the second chapter on', () async {
    expect(await locked('b/01-next', backend: FakeBackend()), isTrue);
  });

  test('an account opens everything, also with an ended session', () async {
    expect(
      await locked(
        'b/01-next',
        backend: FakeBackend(userId: 'A'),
        owner: 'A',
      ),
      isFalse,
    );
    expect(
      await locked('b/01-next', backend: FakeBackend(), owner: 'A'),
      isFalse,
    );
  });

  test('without an account server nothing is locked', () async {
    expect(await locked('b/01-next'), isFalse);
  });

  group('locks', () {
    /// The lesson each of these waits for, null when it is open.
    Future<Map<String, String?>> locks(
      Set<String> done, {
      bool byClass = false,
      String? passed,
    }) async {
      final progress = await testStore(done);
      if (passed != null) await progress.passExam(passed);
      return {
        for (final l in course.lessons)
          l.id: lessonLock(course, progress, l, byClass: byClass)?.id,
      };
    }

    test('lessons open one by one, and a class after the one before', () async {
      expect(await locks({}), {
        'a/01-one': null,
        'a/02-two': 'a/01-one',
        'a/03-three': 'a/01-one',
        'b/01-next': 'a/01-one',
      });
      expect(await locks({'a/01-one'}), {
        'a/01-one': null,
        'a/02-two': null,
        'a/03-three': 'a/02-two',
        'b/01-next': 'a/02-two',
      });
      expect(
        (await locks({'a/01-one', 'a/02-two', 'a/03-three'})).values,
        everyElement(isNull),
      );
    });

    test('what is finished stays open, and only the gap is asked', () async {
      expect(await locks({'a/02-two'}), {
        'a/01-one': null,
        'a/02-two': null,
        'a/03-three': 'a/01-one',
        'b/01-next': 'a/01-one',
      });
      expect((await locks({'b/01-next'}))['b/01-next'], isNull);
    });

    test('from Kelas every class stands alone', () async {
      final all = await locks({}, byClass: true);
      expect(all['b/01-next'], isNull);
      expect(all['a/02-two'], 'a/01-one');
    });

    test('a passed exam opens the class and the next one', () async {
      expect((await locks({}, passed: 'a')).values, everyElement(isNull));
    });

    test('a class begun early goes on from the roadmap too', () async {
      Lesson lesson(String id) => Lesson(
        id: id,
        title: id,
        icon: Icons.code,
        minutes: 3,
        xp: 10,
        steps: const [],
      );
      Chapter chapter(String id) => Chapter(
        id: id,
        title: id,
        icon: Icons.code,
        description: '',
        miniProject: '',
        lessons: [for (var i = 1; i < 4; i++) lesson('$id/$i')],
      );
      final course = courseOf([chapter('a'), chapter('b')]);
      final progress = await testStore({'b/1'});
      String? lock(int i) =>
          lessonLock(course, progress, course.lessons[i], byClass: false)?.id;
      expect([lock(3), lock(4), lock(5)], [null, null, 'b/2']);
    });
  });

  test('the exam is for the class whose turn it is', () async {
    Future<List<bool>> open(Set<String> done, {String? passed}) async {
      final progress = await testStore(done);
      if (passed != null) await progress.passExam(passed);
      return [for (final c in course.chapters) examOpen(course, progress, c)];
    }

    expect(await open({}), [true, false]);
    expect(await open({'a/01-one'}), [true, false]);
    expect(await open({}, passed: 'a'), [false, true]);
    expect(await open({for (final l in course.lessons) l.id}), [false, false]);
  });

  test('Beranda goes on after a passed class, and to it at the end', () async {
    final progress = await testStore();
    await progress.passExam('a');
    expect(nextLesson(course, progress)!.id, 'b/01-next');
    await progress.markDone('b/01-next');
    expect(nextLesson(course, progress)!.id, 'a/01-one');
  });

  test('after a lesson comes the next open one', () async {
    String? after(ProgressStore progress, String id) => lessonAfter(
      course,
      progress,
      course.lessonById(id)!,
      byClass: false,
    )?.id;
    final gap = await testStore({'a/02-two'});
    expect(after(gap, 'a/02-two'), 'a/01-one');
    final skipped = await testStore({'a/01-one', 'a/02-two', 'a/03-three'});
    expect(after(skipped, 'a/03-three'), 'b/01-next');
    await skipped.passExam('b');
    await skipped.markDone('b/01-next');
    expect(after(skipped, 'a/03-three'), isNull);
  });
}
