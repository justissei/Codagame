import 'dart:convert';

import 'package:kodelima/logic/streak.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t1 = DateTime.utc(2026, 1, 1, 8);
final _t2 = DateTime.utc(2026, 1, 2, 8);

Future<ProgressStore> _load([DateTime? now]) =>
    ProgressStore.load(now: () => now ?? _t1);

/// Reads the saved file again, as after closing the app.
Future<ProgressStore> _restart() async => _load(_t2);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts as an empty guest', () async {
    final store = await _load();
    expect(store.done, isEmpty);
    expect(store.unsent, isEmpty);
    expect(store.owner, isNull);
    expect(store.isDone('a/01'), isFalse);
  });

  test('markDone stores and notifies once', () async {
    final store = await _load();
    var calls = 0;
    store.addListener(() => calls++);
    await store.markDone('a/01');
    await store.markDone('a/01');
    expect(store.isDone('a/01'), isTrue);
    expect(store.unsent, [(lessonId: 'a/01', completedAt: _t1)]);
    expect(calls, 1);
  });

  test('an older day that syncs late never shortens the best streak', () async {
    DateTime day(int i) => DateTime(2026, 1, 1 + i);
    Activity on(int i) => (day: day(i), lessonId: 'a/01', goal: 1);
    final now = day(39);
    final store = await _load(now);
    // Three gaps, covered by freezes. Day 3 is still on the other phone.
    await store.mergeActivity([
      for (var i = 0; i < 39; i++)
        if (![3, 7, 9].contains(i)) on(i),
    ]);
    expect(store.bestStreak, 30);
    await store.mergeActivity([on(3)]);
    expect(store.bestStreak, 30);
    expect((await _load(now)).bestStreak, 30);
    await store.clear();
    expect(store.bestStreak, 0);
    expect((await _load(now)).bestStreak, 0);
  });

  test('a restart keeps finish time, sent state and owner', () async {
    final store = await _load();
    await store.markDone('a/01');
    await store.markDone('a/02');
    await store.adopt('A');
    await store.markSent(['a/01']);

    final again = await _restart();
    expect(again.done, {'a/01', 'a/02'});
    expect(again.unsent, [(lessonId: 'a/02', completedAt: _t1)]);
    expect(again.owner, 'A');
  });

  test('finish time is saved in UTC', () async {
    final local = DateTime(2026, 1, 1, 8);
    await (await _load(local)).markDone('a/01');
    expect((await _restart()).unsent.single.completedAt, local.toUtc());
  });

  group('old progress (ids only)', () {
    test('is converted once, as unsent', () async {
      SharedPreferences.setMockInitialValues({
        'completed_lessons_v1': ['a/01', 'a/02'],
      });
      final store = await _load();
      expect(store.unsent, [
        (lessonId: 'a/01', completedAt: _t1),
        (lessonId: 'a/02', completedAt: _t1),
      ]);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('completed_lessons_v1'), isFalse);
      expect((await _restart()).unsent.first.completedAt, _t1);
    });

    test('does not come back after clear', () async {
      SharedPreferences.setMockInitialValues({
        'completed_lessons_v1': ['a/01'],
      });
      await (await _load()).clear();
      expect((await _restart()).done, isEmpty);
    });
  });

  group('adopt', () {
    test('a guest keeps everything, still unsent', () async {
      final store = await _load();
      await store.markDone('a/01');
      await store.adopt('A');
      expect(store.owner, 'A');
      expect(store.unsent.single.lessonId, 'a/01');
    });

    test('the same owner again changes nothing', () async {
      final store = await _load();
      await store.markDone('a/01');
      await store.adopt('A');
      var calls = 0;
      store.addListener(() => calls++);
      await store.adopt('A');
      expect(store.done, {'a/01'});
      expect(calls, 0);
    });

    test('another owner replaces the progress', () async {
      final store = await _load();
      await store.markDone('a/01');
      await store.adopt('A');
      await store.adopt('B');
      expect(store.owner, 'B');
      expect(store.done, isEmpty);
    });
  });

  group('mergeRemote', () {
    test('adds what is missing and takes over the finish times', () async {
      final store = await _load();
      await store.markDone('a/01');
      var calls = 0;
      store.addListener(() => calls++);
      await store.mergeRemote([
        (lessonId: 'a/01', completedAt: _t2),
        (lessonId: 'a/02', completedAt: _t2),
      ]);
      expect(store.done, {'a/01', 'a/02'});
      expect(store.finishedAt('a/01'), _t2);
      expect(store.unsent, isEmpty);
      expect(calls, 1);
      await store.mergeRemote([(lessonId: 'a/01', completedAt: _t2)]);
      expect(calls, 1);
    });

    test('never removes a lesson, and stays quiet without news', () async {
      final store = await _load();
      await store.markDone('a/01');
      var calls = 0;
      store.addListener(() => calls++);
      await store.mergeRemote([]);
      expect(store.done, {'a/01'});
      expect(calls, 0);
    });
  });

  test('markSent ignores unknown lessons and notifies once', () async {
    final store = await _load();
    await store.markDone('a/01');
    var calls = 0;
    store.addListener(() => calls++);
    await store.markSent(['a/01', 'a/99']);
    await store.markSent(['a/01']);
    expect(store.unsent, isEmpty);
    expect(store.done, {'a/01'});
    expect(calls, 1);
  });

  test('clear leaves an empty guest', () async {
    final store = await _load();
    await store.markDone('a/01');
    await store.adopt('A');
    await store.clear();
    expect(store.done, isEmpty);
    expect(store.owner, isNull);
    expect((await _restart()).owner, isNull);
  });

  final broken = {
    'not json': '{',
    'not an object': '[]',
    'lessons missing': '{"owner":null}',
    'owner of the wrong type': '{"owner":1,"lessons":{}}',
    'lesson of the wrong type': '{"owner":null,"lessons":{"a/01":true}}',
    'bad date':
        '{"owner":null,"lessons":{"a/01":{"at":"kemarin","sent":false}}}',
    'sent missing':
        '{"owner":null,"lessons":{"a/01":{"at":"2026-01-01T00:00:00Z"}}}',
    'goal missing': '{"owner":null,"lessons":{},"activity":[]}',
    'goal out of range':
        '{"owner":null,"lessons":{},"activity":[],"goal":0,"goalSent":true}',
    'boxes of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"boxes":{"a":1}}',
    'editor theme of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"editorTheme":1}',
    'photo of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"photo":1}',
    'roadmap of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"roadmap":1}',
    'recent of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"recent":[1]}',
    'name of the wrong type':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"name":1}',
    'reminder past midnight':
        '{"owner":null,"lessons":{},"activity":[],"goal":1,"goalSent":true,'
        '"reminder":1440}',
    'activity on a day that does not exist':
        '{"owner":null,"lessons":{},"goal":1,"goalSent":true,"activity":'
        '[{"day":"2026-02-31","lesson":"a/01","goal":1,"sent":true}]}',
    'activity with a bad goal':
        '{"owner":null,"lessons":{},"goal":1,"goalSent":true,"activity":'
        '[{"day":"2026-02-01","lesson":"a/01","goal":21,"sent":true}]}',
  };
  for (final MapEntry(key: name, value: raw) in broken.entries) {
    test('$name: starts empty and sets the file aside', () async {
      SharedPreferences.setMockInitialValues({'progress_v2': raw});
      final store = await _load();
      expect(store.done, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('progress_v2_bad'), raw);

      await store.markDone('a/01');
      expect((await _restart()).done, {'a/01'});
    });
  }

  test('the saved file has the documented shape', () async {
    await (await _load()).markDone('a/01');
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('progress_v2')!), {
      'owner': null,
      'lessons': {
        'a/01': {'at': '2026-01-01T08:00:00.000Z', 'sent': false},
      },
      'activity': [
        {'day': '2026-01-01', 'lesson': 'a/01', 'goal': 1, 'sent': false},
      ],
      'best': 0,
      'goal': 1,
      'goalSent': true,
      'boxes': <String, Object?>{},
      'skips': <String, Object?>{},
      'editorTheme': null,
      'photo': null,
      'photoSent': true,
      'frame': null,
      'frameSent': true,
      'about': {'role': null, 'bio': '', 'stickers': ''},
      'aboutSent': true,
      'coins': <Object?>[],
      'roadmap': null,
      'recent': <Object?>[],
      'seenClasses': <String>[],
      'name': '',
      'nameSent': true,
      'reminder': null,
    });
  });

  test('coins and the frame come back, and go with the account', () async {
    final store = await _load();
    await store.adopt('A');
    await store.mergeCoins([
      (kind: 'lesson', ref: 'a/01', amount: 12),
      (kind: 'goal', ref: '2026-01-01', amount: 5),
      (kind: 'purchase', ref: 'frame-garis', amount: -10),
    ]);
    await store.setFrame('garis');
    final again = await _restart();
    expect((again.coins, again.coinsForLesson('a/01')), (7, 12));
    expect(again.owns('frame-garis'), isTrue);
    expect((again.frame, again.frameSent), ('garis', false));
    // An older answer that arrives late takes nothing away.
    await again.mergeCoins([(kind: 'lesson', ref: 'a/01', amount: 12)]);
    expect(again.coins, 7);
    await again.adopt('B');
    expect((again.coins, again.frame, again.frameSent), (0, null, true));
  });

  test('the profile comes back, and goes with the account', () async {
    final store = await _load();
    await store.adopt('A');
    const about = (role: 'design', bio: 'Belajar malam.', stickers: 'html,js');
    await store.setAbout(about);
    final again = await _restart();
    expect((again.about, again.aboutSent), (about, false));
    await again.mergeAbout(noAbout);
    expect(again.about, about, reason: 'not sent yet');
    await again.adopt('B');
    expect((again.about, again.aboutSent), (noAbout, true));
  });

  test('a description is one line of at most 150', () {
    expect(cleanBio('  Halo\n\n dunia '), 'Halo dunia');
    expect(cleanBio('x' * 200), 'x' * 150);
    expect(cleanBio('${'x' * 149} y'), 'x' * 149);
  });

  test('the last four places come back, newest first', () async {
    final store = await _load();
    await store.setRoadmap('Fullstack');
    for (final place in ['a', 'b', 'c', 'a', 'd', 'e']) {
      await store.visited(place);
    }
    final again = await _restart();
    expect(again.recent, ['e', 'd', 'a', 'c']);
    expect(again.roadmap, 'Fullstack');
    await again.clear();
    expect(again.recent, isEmpty);
    expect(again.roadmap, isNull);
  });

  group('reward boxes', () {
    test('opened boxes and the editor theme survive a restart', () async {
      final store = await _load();
      await store.claim('html-basics');
      await store.setEditorTheme('html-basics');
      final again = await _restart();
      expect(again.openedBoxes, {'html-basics'});
      expect(again.unsentRewards, [(id: 'html-basics', at: _t1)]);
      expect(again.editorTheme, 'html-basics');
    });

    test('merging marks what the account has as sent', () async {
      final store = await _load();
      await store.claim('html-basics');
      await store.mergeRewards([
        (id: 'html-basics', at: _t2),
        (id: 'css-basics', at: _t2),
      ]);
      expect(store.rewardAt('html-basics'), _t2, reason: 'the account wins');
      expect(store.openedBoxes, {'html-basics', 'css-basics'});
      expect(store.unsentRewards, isEmpty);
      var calls = 0;
      store.addListener(() => calls++);
      await store.mergeRewards([(id: 'css-basics', at: _t2)]);
      await store.claim('css-basics');
      expect(calls, 0);
      expect(store.unsentRewards, isEmpty);
    });

    test('the saved reward has its time', () async {
      await (await _load()).claim('html-basics');
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString('progress_v2')!) as Map;
      expect(saved['boxes'], {
        'html-basics': {'at': '2026-01-01T08:00:00.000Z', 'sent': false},
      });
    });

    test('a box from before times gets that of the last lesson', () async {
      SharedPreferences.setMockInitialValues({
        'progress_v2':
            '{"owner":null,"lessons":{'
            '"html-basics/01":{"at":"2026-01-02T08:00:00Z","sent":true},'
            '"html-basics/02":{"at":"2026-01-01T08:00:00Z","sent":true},'
            '"css-basics/01":{"at":"2026-01-05T08:00:00Z","sent":true}},'
            '"activity":[],"goal":1,"goalSent":true,'
            '"boxes":{"html-basics":false,"js-basics":true}}',
      });
      final store = await _load();
      expect(store.unsentRewards, [(id: 'html-basics', at: _t2)]);
      expect(store.openedBoxes, {'html-basics', 'js-basics'});
    });

    test('a double XP is no box and brings no freeze; a box does', () async {
      final store = await _load();
      await store.claim('xp-week');
      expect(store.openedBoxes, isEmpty);
      expect(store.streak.freezes, 0);
      await store.claim('html-basics');
      expect(store.streak.freezes, 1);
    });

    test('a box that syncs with a later day never shortens the best '
        'streak', () async {
      var now = DateTime(2026, 1, 1, 12);
      final store = await ProgressStore.load(now: () => now);
      await store.claim('html-basics');
      for (final day in [1, 2, 3, 5]) {
        now = DateTime(2026, 1, day, 12);
        await store.markDone('a/01');
      }
      expect(store.bestStreak, 4);
      await store.mergeRewards([(id: 'html-basics', at: now.toUtc())]);
      expect(store.streak.days, 1);
      expect(store.bestStreak, 4);
      expect(store.streakReachedOn(4), isNull);
      expect(store.streakReachedOn(3), DateTime.utc(2026, 1, 3));
    });

    test('the freeze of a box covers the same day in the week and the '
        'streak', () async {
      var now = DateTime(2026, 1, 5, 12);
      final store = await ProgressStore.load(now: () => now);
      await store.claim('html-basics');
      for (final day in [5, 6, 8]) {
        now = DateTime(2026, 1, day, 12);
        await store.markDone('a/01');
      }
      expect(store.streak.days, 3);
      expect(store.week, [
        DayMark.reached,
        DayMark.reached,
        DayMark.saved,
        DayMark.reached,
        null,
        null,
        null,
      ]);
    });

    test('a guest takes them along; another account starts without', () async {
      final store = await _load();
      await store.claim('html-basics');
      await store.setEditorTheme('html-basics');
      await store.setPhoto('html');
      await store.adopt('A');
      expect(store.unsentRewards, [(id: 'html-basics', at: _t1)]);
      expect(store.editorTheme, 'html-basics');
      expect((await _load()).photo, 'html');
      await store.adopt('B');
      expect(store.openedBoxes, isEmpty);
      expect(store.editorTheme, isNull);
      expect(store.photo, isNull);
    });
  });

  test('a passed exam survives a restart, and the account time wins', () async {
    final store = await _load();
    await store.passExam('html-basics');
    final again = await _restart();
    expect(again.skipped, {'html-basics'});
    expect(again.unsentSkips, [(classId: 'html-basics', at: _t1)]);
    expect(again.done, isEmpty, reason: 'the lessons are not finished');
    await again.mergeSkips([(classId: 'html-basics', at: _t2)]);
    expect(again.unsentSkips, isEmpty);
    await again.clear();
    expect(again.skipped, isEmpty);
  });

  test('a file from before reward boxes keeps its progress', () async {
    SharedPreferences.setMockInitialValues({
      'progress_v2':
          '{"owner":"A","lessons":{},"activity":[],"goal":3,"goalSent":true}',
    });
    final store = await _load();
    expect((store.owner, store.goal), ('A', 3));
    expect(store.openedBoxes, isEmpty);
    expect(store.skipped, isEmpty);
  });

  group('daily goal and streak', () {
    late DateTime now;
    late ProgressStore store;
    final day1 = DateTime.utc(2026), day2 = DateTime.utc(2026, 1, 2);

    setUp(() async {
      now = DateTime(2026, 1, 1, 8);
      store = await ProgressStore.load(now: () => now);
    });

    test('a repeat counts for its day, and keeps XP and finish time', () async {
      await store.markDone('a/01');
      expect(store.goalMet, isTrue);
      expect(store.streak.days, 1);

      now = DateTime(2026, 1, 2, 8);
      expect(store.doneToday, 0);
      expect(store.goalMet, isFalse);
      expect(store.streak.days, 1, reason: 'today can still be finished');
      await store.markDone('a/01');
      expect(store.doneToday, 1);
      expect(store.streak.days, 2);
      expect(store.unsent.single.completedAt, DateTime(2026, 1, 1, 8).toUtc());
      expect(store.unsentActivity.map((a) => a.day), [day1, day2]);
    });

    test('the same lesson twice in a day counts once', () async {
      await store.setGoal(2);
      await store.markDone('a/01');
      await store.markDone('a/01');
      expect(store.doneToday, 1);
      expect(store.goalMet, isFalse);
    });

    test('a lower goal also counts for today, not for past days', () async {
      await store.setGoal(3);
      await store.markDone('a/01');
      now = DateTime(2026, 1, 2, 8);
      await store.markDone('a/01');
      await store.markActivitySent(store.unsentActivity);
      await store.setGoal(1);
      expect(store.goalMet, isTrue);
      expect(store.streak.days, 1);
      expect(store.unsentActivity, [(day: day2, lessonId: 'a/01', goal: 1)]);
    });

    test('a higher goal keeps a day that was already reached', () async {
      await store.markDone('a/01');
      await store.setGoal(3);
      expect(store.goalMet, isFalse);
      expect(store.streak.days, 1);
    });

    test('a restart keeps days and goal', () async {
      await store.setGoal(2);
      await store.markDone('a/01');
      await store.markActivitySent(store.unsentActivity);
      await store.markGoalSent(2);
      final again = await ProgressStore.load(now: () => now);
      expect(again.goal, 2);
      expect(again.unsentGoal, isNull);
      expect(again.doneToday, 1);
      expect(again.unsentActivity, isEmpty);
    });

    test('progress from before streaks counts on its finish days', () async {
      SharedPreferences.setMockInitialValues({
        'progress_v2': jsonEncode({
          'owner': 'A',
          'lessons': {
            for (final d in [1, 2])
              'a/0$d': {
                'at': DateTime(2026, 1, d, 8).toUtc().toIso8601String(),
                'sent': true,
              },
          },
        }),
      });
      now = DateTime(2026, 1, 2, 9);
      store = await ProgressStore.load(now: () => now);
      expect(store.streak.days, 2);
      expect(store.unsentActivity, hasLength(2));
      expect(store.unsent, isEmpty);
    });

    test('a guest takes days and goal along; another account starts '
        'empty', () async {
      await store.setGoal(2);
      await store.markDone('a/01');
      await store.adopt('A');
      expect(store.unsentGoal, 2);
      expect(store.unsentActivity, hasLength(1));
      await store.adopt('B');
      expect(store.goal, 1);
      expect(store.unsentGoal, isNull);
      expect(store.doneToday, 0);
    });

    test('clear resets days and goal', () async {
      await store.setGoal(2);
      await store.markDone('a/01');
      await store.clear();
      expect((store.goal, store.unsentGoal, store.doneToday), (1, null, 0));
    });

    test('merging joins days and keeps the lowest goal', () async {
      await store.setGoal(2);
      await store.markDone('a/01');
      await store.markDone('a/02');
      await store.markActivitySent(store.unsentActivity);
      await store.mergeActivity([
        (day: day1, lessonId: 'a/01', goal: 1),
        (day: day1, lessonId: 'a/02', goal: 5),
        (day: day1, lessonId: 'a/03', goal: 2),
      ]);
      expect(store.doneToday, 3);
      // The account has a higher goal here, so it needs ours.
      expect(store.unsentActivity, [(day: day1, lessonId: 'a/02', goal: 2)]);

      var calls = 0;
      store.addListener(() => calls++);
      await store.mergeActivity([(day: day1, lessonId: 'a/01', goal: 1)]);
      expect(calls, 0);
    });

    test('the goal of the account applies unless changed here', () async {
      await store.setGoal(4);
      await store.markDone('a/01');
      await store.markGoalSent(3);
      await store.mergeGoal(2);
      expect(store.goal, 4, reason: 'not sent yet');
      await store.markGoalSent(4);
      await store.mergeGoal(1);
      expect(store.goal, 1);
      expect(store.unsentGoal, isNull);
      expect(store.streak.days, 1, reason: 'today follows the lower goal');
    });

    test('a goal lowered while sending is sent again', () async {
      await store.setGoal(3);
      await store.markDone('a/01');
      final sending = store.unsentActivity;
      await store.setGoal(1);
      await store.markActivitySent(sending);
      expect(store.unsentActivity.single.goal, 1);
    });
  });

  group('name and reminder', () {
    late ProgressStore store;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = await ProgressStore.load(now: () => DateTime(2026, 1, 1, 8));
    });

    test('a name is trimmed and at most 50 characters', () {
      expect(cleanName('  Rani '), 'Rani');
      expect(cleanName('   '), '');
      expect(cleanName('🙂' * 60), '🙂' * 50);
      expect(cleanName('${'a' * 49} b'), 'a' * 49);
    });

    test('both survive a restart and are cleared together', () async {
      expect((store.name, store.unsentName, store.reminder), ('', null, null));
      await store.setName(' Rani ');
      await store.setReminder(0);
      final again = await ProgressStore.load(
        now: () => DateTime(2026, 1, 1, 8),
      );
      expect(
        (again.name, again.unsentName, again.reminder),
        ('Rani', 'Rani', 0),
      );
      expect(again.reminderTimes, hasLength(13));
      await again.clear();
      expect((again.name, again.unsentName, again.reminder), ('', null, null));
      expect(again.reminderTimes, isEmpty);
    });

    test('a photo changed while the old one is sent stays unsent', () async {
      await store.setPhoto('html');
      await store.setPhoto(null);
      await store.markPhotoSent('html');
      await store.mergePhoto('html');
      expect((store.photo, store.photoSent), (null, false));
      await store.markPhotoSent(null);
      await store.mergePhoto('css');
      expect((store.photo, store.photoSent), ('css', true));
    });

    test('a photo from when it stayed on the device is still sent', () async {
      for (final (photo, sent) in [('"html"', false), ('null', true)]) {
        SharedPreferences.setMockInitialValues({
          'progress_v2':
              '{"owner":"A","lessons":{},"activity":[],"goal":1,'
              '"goalSent":true,"photo":$photo}',
        });
        final old = await ProgressStore.load();
        expect(old.photoSent, sent, reason: photo);
      }
    });

    test('a name changed while the old one is sent stays unsent', () async {
      await store.setName('Rani');
      await store.setName('Sari');
      await store.markNameSent('Rani');
      await store.mergeName('Rani');
      expect((store.name, store.unsentName), ('Sari', 'Sari'));
      await store.markNameSent('Sari');
      await store.mergeName('Rani');
      expect((store.name, store.unsentName), ('Rani', null));
    });
  });
}
