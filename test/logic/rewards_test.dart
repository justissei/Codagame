import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/rewards.dart';
import 'package:kodelima/screens/home_logic.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await progress.claim(chapter.id);
    expect(boxStateOf(chapter, progress), BoxState.opened);
  });

  test('an opened box stays open when a lesson is added later', () async {
    final progress = await testStore({ids.first});
    await progress.claim(chapter.id);
    expect(boxStateOf(chapter, progress), BoxState.opened);
  });

  test('no box without lessons or without a reward', () async {
    final progress = await testStore();
    final [noReward, noLessons] = testCourse().chapters;
    expect(boxStateOf(noReward, progress), isNull);
    expect(boxStateOf(noLessons, progress), isNull);
  });

  group('double XP', () {
    const week = StreakSticker.week;
    var now = DateTime(2026, 1, 25, 20);
    late ProgressStore progress;

    /// Studies the same lesson on [count] days, the first being 25 January.
    Future<void> study(int count) async {
      SharedPreferences.setMockInitialValues({});
      progress = await ProgressStore.load(now: () => now);
      for (var i = 0; i < count; i++) {
        now = DateTime(2026, 1, 25 + i, 20);
        await progress.markDone(ids.first);
      }
    }

    test('can be started from the day the sticker is earned until the end '
        'of its last day', () async {
      await study(6);
      expect(week.lastDay(progress), isNull);
      await study(7); // Up to 31 January.
      expect(week.lastDay(progress), DateTime.utc(2026, 2, 1));
      now = DateTime(2026, 2, 1, 23, 59);
      expect(week.lastDay(progress), isNotNull);
      now = DateTime(2026, 2, 2);
      expect(week.lastDay(progress), isNull);
      expect(week.runsUntil(progress), isNull);
    });

    test('a lesson finished on two phones is worth the same on both', () async {
      SharedPreferences.setMockInitialValues({});
      now = DateTime(2026, 1, 25, 10);
      progress = await ProgressStore.load(now: () => now);
      await progress.markDone(ids.first);
      // The other phone finished it during its double XP and synced first.
      await progress.mergeRewards([
        (id: week.boostId, at: DateTime(2026, 1, 25, 12).toUtc()),
      ]);
      await progress.mergeRemote([
        (
          lessonId: ids.first,
          completedAt: DateTime(2026, 1, 25, 12, 10).toUtc(),
        ),
      ]);
      expect(isDoubled(ids.first, progress), isTrue);
    });

    test(
      'is not running before its start on a phone whose clock is behind',
      () async {
        await study(1);
        await progress.mergeRewards([
          (id: week.boostId, at: now.add(const Duration(hours: 1)).toUtc()),
        ]);
        expect(week.runsUntil(progress), isNull);
      },
    );

    test('a longer streak waits longer', () async {
      await study(30); // Up to 23 February.
      expect(StreakSticker.month.lastDay(progress), DateTime.utc(2026, 2, 26));
      await study(100); // Up to 4 May.
      expect(
        StreakSticker.hundred.lastDay(progress),
        DateTime.utc(2026, 5, 11),
      );
    });

    test('doubles new lessons until its time is up, and works once', () async {
      await study(7);
      final start = now = DateTime(2026, 2, 1, 12);
      await progress.claim(week.boostId);
      expect(week.lastDay(progress), isNull);
      expect(week.runsUntil(progress), start.toUtc().add(week.boost));

      await progress.markDone(ids.first); // A repeat.
      now = start.add(const Duration(minutes: 29, seconds: 59));
      await progress.markDone(ids[1]);
      now = start.add(const Duration(minutes: 30));
      expect(week.runsUntil(progress), isNull);
      await progress.markDone(ids[2]);
      expect(
        [for (final id in ids) isDoubled(id, progress)],
        [false, true, false],
      );
      expect(totalXp(rewardCourse(), progress), 40);

      await progress.claim(week.boostId);
      expect(week.runsUntil(progress), isNull);
    });
  });
}
