import 'package:codagame/logic/access.dart';
import 'package:codagame/logic/sync.dart';
import 'package:codagame/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
