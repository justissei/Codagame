import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/rewards.dart';

import '../support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final chapter = rewardCourse().chapters.first;
  final ids = [for (final l in chapter.lessons) l.id];

  test('a box is locked until every lesson is finished', () async {
    final progress = await testStore();
    expect(boxStateOf(chapter, progress), BoxState.locked);
    for (final id in ids) {
      expect(boxStateOf(chapter, progress), BoxState.locked);
      await progress.markDone(id);
    }
    expect(boxStateOf(chapter, progress), BoxState.ready);
    await progress.openBox(chapter.id);
    expect(boxStateOf(chapter, progress), BoxState.opened);
  });

  test('an opened box stays open when a lesson is added later', () async {
    final progress = await testStore({ids.first});
    await progress.openBox(chapter.id);
    expect(boxStateOf(chapter, progress), BoxState.opened);
  });

  test('no box without lessons or without a reward', () async {
    final progress = await testStore();
    final [noReward, noLessons] = testCourse().chapters;
    expect(boxStateOf(noReward, progress), isNull);
    expect(boxStateOf(noLessons, progress), isNull);
  });
}
