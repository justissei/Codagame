import 'dart:async';

import 'package:kodelima/logic/shop.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';

final _t = DateTime.utc(2026, 1, 1);

Future<bool> _neverAsked(String unsent) async => fail('must not ask');

void main() {
  late ProgressStore progress;
  late FakeBackend backend;
  late AccountSync account;

  Future<void> start({
    FakeBackend? server,
    List<String> done = const [],
  }) async {
    SharedPreferences.setMockInitialValues({});
    progress = await ProgressStore.load(now: () => _t);
    for (final id in done) {
      await progress.markDone(id);
    }
    backend = server ?? FakeBackend();
    account = AccountSync(progress, backend: backend, xpOf: (_) => 10);
    addTearDown(account.dispose);
  }

  Future<void> signIn(String user) => account.verifyCode(
    '$user@example.com',
    '123456',
    confirmDiscard: _neverAsked,
  );

  test('signing in joins guest and account progress on both sides', () async {
    await start(
      server: FakeBackend()
        ..rows['A'] = {'a/03': (lessonId: 'a/03', completedAt: _t)},
      done: ['a/01', 'a/02'],
    );
    expect(account.signedIn, isFalse);
    await signIn('A');
    await account.sync();

    expect(account.signedIn, isTrue);
    expect(account.email, 'A@example.com');
    expect(progress.done, {'a/01', 'a/02', 'a/03'});
    expect(backend.rows['A']!.keys, {'a/01', 'a/02', 'a/03'});
    expect(backend.xp['a/01'], 10);
    expect(account.unsent, 0);
  });

  test('a finished lesson is sent without being asked', () async {
    await start();
    await signIn('A');
    await account.sync();
    await progress.markDone('a/01');
    await pumpEventQueue();
    expect(backend.rows['A']!.keys, {'a/01'});
  });

  test('offline work waits and goes out with the next sync', () async {
    await start();
    await signIn('A');
    await account.sync();
    backend.failWith = BackendError.offline;
    await progress.markDone('a/01');
    await account.sync();
    expect(account.failed, isTrue);
    expect(account.unsent, 1);

    backend.failWith = null;
    await account.sync();
    expect(account.failed, isFalse);
    expect(account.unsent, 0);
    expect(backend.rows['A']!.keys, {'a/01'});
  });

  test('a lesson finished while saving is not marked as sent', () async {
    await start(done: ['a/01']);
    final hold = backend.holdSave = Completer();
    await signIn('A');
    await pumpEventQueue();
    expect(backend.saves, 1);

    await progress.markDone('a/02');
    backend
      ..holdSave = null
      ..failWith = null;
    hold.complete();
    await account.sync();
    expect(backend.rows['A']!.keys, {'a/01', 'a/02'});
    expect(backend.saves, 2);
    expect(account.unsent, 0);
  });

  test('signing out while fetching leaves an empty guest', () async {
    await start(
      server: FakeBackend()
        ..rows['A'] = {'a/03': (lessonId: 'a/03', completedAt: _t)},
    );
    final hold = backend.holdFetch = Completer();
    await signIn('A');
    await pumpEventQueue();
    expect(backend.fetches, 1);

    expect(await account.signOut(), isTrue);
    hold.complete();
    await pumpEventQueue();
    expect(progress.done, isEmpty);
    expect(progress.owner, isNull);
    expect(account.signedIn, isFalse);
    expect(backend.userId, isNull);
  });

  test('two syncs at once never overlap', () async {
    await start();
    await signIn('A');
    await account.sync();
    final before = backend.fetches;
    final hold = backend.holdFetch = Completer();
    final first = account.sync();
    final second = account.sync();
    await pumpEventQueue();
    expect(backend.fetches, before + 1);
    hold.complete();
    await Future.wait([first, second]);
    expect(backend.fetches, before + 2);
  });

  group('sign out with unsent work', () {
    setUp(() async {
      await start();
      await signIn('A');
      await account.sync();
      backend.failWith = BackendError.offline;
      await progress.markDone('a/01');
      await account.sync();
    });

    test('sends it first when online', () async {
      backend.failWith = null;
      expect(await account.signOut(), isTrue);
      expect(backend.rows['A']!.keys, {'a/01'});
      expect(progress.done, isEmpty);
    });

    test('offline keeps everything until told to discard', () async {
      expect(await account.signOut(), isFalse);
      expect(account.signedIn, isTrue);
      expect(progress.done, {'a/01'});

      expect(await account.signOut(discardUnsent: true), isTrue);
      expect(progress.done, isEmpty);
      expect(account.failed, isFalse);
    });
  });

  group('another account signs in', () {
    setUp(() async {
      await start();
      await signIn('A');
      await account.sync();
    });

    Future<void> leaveUnsent() async {
      backend.endSession();
      await progress.markDone('a/01');
      await pumpEventQueue();
    }

    test('without unsent work it just switches', () async {
      await progress.markDone('a/01');
      await account.sync();
      backend.endSession();
      await signIn('B');
      expect(progress.owner, 'B');
      expect(progress.done, isEmpty);
    });

    test('"no" keeps the old progress and ends the new session', () async {
      await leaveUnsent();
      String? asked;
      final ok = await account.verifyCode(
        'B@example.com',
        '123456',
        confirmDiscard: (n) async {
          asked = n;
          return false;
        },
      );
      expect(asked, '1 pelajaran');
      expect(ok, isFalse);
      expect(backend.userId, isNull);
      expect(progress.owner, 'A');
      expect(progress.done, {'a/01'});
      expect(backend.rows['B'], isNull);
    });

    test('"yes" replaces it, and nothing of A reaches B', () async {
      await leaveUnsent();
      final ok = await account.verifyCode(
        'B@example.com',
        '123456',
        confirmDiscard: (_) async => true,
      );
      await account.sync();
      expect(ok, isTrue);
      expect(progress.owner, 'B');
      expect(progress.done, isEmpty);
      expect(backend.rows['B'], isNull);
    });
  });

  test(
    'a stale sync after a failure does not hold back the new account',
    () async {
      await start(
        server: FakeBackend()
          ..rows['B'] = {'a/03': (lessonId: 'a/03', completedAt: _t)},
      );
      await signIn('A');
      await account.sync();
      backend.failWith = BackendError.offline;
      await account.sync();
      backend.failWith = null;
      final hold = backend.holdFetch = Completer();
      unawaited(account.sync());
      await pumpEventQueue();

      backend.endSession();
      await signIn('B');
      hold.complete();
      await pumpEventQueue();
      expect(progress.done, {'a/03'});
      expect(account.failed, isFalse);
    },
  );

  test('a late failure of the old account does not stop the new one', () async {
    await start(
      server: FakeBackend()
        ..rows['B'] = {'a/03': (lessonId: 'a/03', completedAt: _t)},
    );
    await signIn('A');
    await account.sync();
    final hold = backend.holdFetch = Completer();
    unawaited(account.sync());
    await pumpEventQueue();

    backend.endSession();
    await signIn('B');
    backend.holdFetch = null;
    hold.completeError(const BackendException(BackendError.slow));
    await pumpEventQueue();
    expect(progress.done, {'a/03'});
    expect(account.failed, isFalse);
  });

  test('a session that ends by itself keeps the progress', () async {
    await start(done: ['a/01']);
    await signIn('A');
    await account.sync();
    var calls = 0;
    account.addListener(() => calls++);
    backend.endSession();
    await pumpEventQueue();
    expect(account.sessionEnded, isTrue);
    expect(account.signedIn, isTrue);
    expect(progress.done, {'a/01'});
    expect(calls, greaterThan(0));

    await signIn('A');
    expect(account.sessionEnded, isFalse);
  });

  test('a wrong code changes nothing', () async {
    await start(done: ['a/01']);
    await expectLater(
      account.verifyCode(
        'A@example.com',
        '000000',
        confirmDiscard: _neverAsked,
      ),
      throwsA(
        isA<BackendException>().having(
          (e) => e.error,
          'error',
          BackendError.wrongCode,
        ),
      ),
    );
    expect(progress.owner, isNull);
    expect(account.unsent, 1);
  });

  test('without a backend there are no accounts', () async {
    await start(done: ['a/01']);
    final guestOnly = AccountSync(progress, xpOf: (_) => 10);
    addTearDown(guestOnly.dispose);
    await guestOnly.sync();
    expect(guestOnly.available, isFalse);
    expect(guestOnly.signedIn, isFalse);
    expect(guestOnly.failed, isFalse);
    expect(progress.done, {'a/01'});
  });

  group('reward boxes', () {
    test('two devices end up with the same rewards and times', () async {
      final earlier = DateTime.utc(2025, 12, 31);
      await start(
        server: FakeBackend()
          ..rewards['A'] = {'css-basics': earlier, 'xp-week': earlier},
      );
      await progress.claim('xp-week');
      await progress.claim('html-basics');
      await signIn('A');
      await account.sync();
      expect(backend.rewards['A'], {
        'css-basics': earlier,
        'xp-week': earlier,
        'html-basics': _t,
      });
      expect(progress.rewardAt('xp-week'), earlier);
      expect(progress.openedBoxes, {'css-basics', 'html-basics'});
      expect(progress.unsentRewards, isEmpty);
    });

    test('an unsent box does not hold back signing out', () async {
      await start();
      await signIn('A');
      await account.sync();
      backend.failWith = BackendError.offline;
      await progress.claim('html-basics');
      await pumpEventQueue();
      expect(await account.signOut(), isTrue);
      expect(progress.openedBoxes, isEmpty);
    });

    test('switching accounts while sending a box keeps the new account '
        'clean', () async {
      await start();
      await signIn('A');
      await account.sync();
      final hold = backend.holdRewards = Completer();
      await progress.claim('html-basics');
      await pumpEventQueue();
      backend.endSession();
      await signIn('B');
      backend.holdRewards = null;
      hold.complete();
      await pumpEventQueue();
      expect(progress.owner, 'B');
      expect(progress.openedBoxes, isEmpty);
      expect(backend.rewards['B'], isNull);
    });
  });

  test('exams passed as a guest or elsewhere come together', () async {
    await start(server: FakeBackend()..skips['A'] = {'css-basics': _t});
    await progress.passExam('html-basics');
    await signIn('A');
    await account.sync();
    expect(backend.skips['A']!.keys, {'css-basics', 'html-basics'});
    expect(progress.skipped, {'css-basics', 'html-basics'});
    expect(progress.unsentSkips, isEmpty);

    backend.failWith = BackendError.offline;
    await progress.passExam('js-basics');
    await pumpEventQueue();
    expect(progress.unsentSkips, hasLength(1));
    expect(account.unsentWork, '1 kelulusan ujian');
    expect(await account.signOut(), isFalse, reason: 'it would be lost');
    expect(progress.skipped, contains('js-basics'));
    backend.failWith = null;
    await account.sync();
    expect(backend.skips['A'], contains('js-basics'));
    expect(await account.signOut(), isTrue);
  });

  group('days and goal', () {
    final today = DateTime.utc(2026);

    test('two devices end up with the same days', () async {
      await start(
        server: FakeBackend()
          ..rows['A'] = {'a/03': (lessonId: 'a/03', completedAt: _t)}
          ..activity['A'] = {
            (DateTime.utc(2025, 12, 31), 'a/03'): 1,
            (today, 'a/03'): 1,
          },
        done: ['a/01'],
      );
      await signIn('A');
      await account.sync();
      expect(backend.activity['A']!.keys, hasLength(3));
      expect(progress.doneToday, 2);
      expect(progress.streak.days, 2);
      expect(account.unsent, 0);
    });

    test('a lower goal from another device is kept', () async {
      await start(server: FakeBackend()..activity['A'] = {(today, 'a/01'): 1});
      await progress.setGoal(3);
      await progress.markDone('a/01');
      await signIn('A');
      await account.sync();
      expect(backend.activity['A'], {(today, 'a/01'): 1});
      expect(progress.streak.days, 1);
    });

    test(
      'a goal lowered here also counts for today on another device',
      () async {
        await start(server: FakeBackend()..goals['A'] = 3);
        await signIn('A');
        await account.sync();
        backend.failWith = BackendError.offline;
        await progress.setGoal(1);
        await pumpEventQueue();
        backend
          ..failWith = null
          ..activity['A'] = {
            (today, 'a/01'): 3,
            (DateTime.utc(2025, 12, 30), 'a/01'): 3,
          };
        await account.sync();
        expect(progress.goalMet, isTrue);
        expect(progress.streak.days, 1);
        expect(backend.activity['A'], {
          (today, 'a/01'): 1,
          (DateTime.utc(2025, 12, 30), 'a/01'): 3,
        });
      },
    );

    test('the goal of a fresh device does not lower the account', () async {
      await start(
        server: FakeBackend()
          ..goals['A'] = 3
          ..activity['A'] = {(today, 'a/01'): 3},
      );
      await signIn('A');
      await account.sync();
      expect(backend.activity['A'], {(today, 'a/01'): 3});
      expect(progress.streak.days, 0);
    });

    test('signing out between goal and name leaves no name behind', () async {
      await start(
        server: FakeBackend()
          ..goals['A'] = 3
          ..names['A'] = 'Rani',
      );
      var left = false;
      progress.addListener(() {
        if (progress.goal == 3 && !left) {
          left = true;
          unawaited(account.signOut(discardUnsent: true));
        }
      });
      await signIn('A');
      await pumpEventQueue();
      expect(left, isTrue);
      expect((progress.owner, progress.name), (null, ''));
    });

    test('a repeat is sent, and holds back signing out offline', () async {
      await start(
        server: FakeBackend()
          ..rows['A'] = {'a/01': (lessonId: 'a/01', completedAt: _t)},
      );
      await signIn('A');
      await account.sync();
      backend.failWith = BackendError.offline;
      await progress.markDone('a/01');
      await pumpEventQueue();
      expect(account.unsent, 1);
      expect(await account.signOut(), isFalse);

      backend.failWith = null;
      expect(await account.signOut(), isTrue);
      expect(backend.activity['A']!.keys, [(today, 'a/01')]);
    });

    test('a changed goal is sent without being asked', () async {
      await start(server: FakeBackend()..goals['A'] = 3);
      await signIn('A');
      await account.sync();
      expect(progress.goal, 3);
      await progress.setGoal(2);
      await pumpEventQueue();
      expect(backend.goals['A'], 2);
      expect(progress.unsentGoal, isNull);
    });

    test('an unsent goal does not hold back signing out', () async {
      await start();
      await signIn('A');
      await account.sync();
      backend.failWith = BackendError.offline;
      await progress.setGoal(2);
      await pumpEventQueue();
      expect(await account.signOut(), isTrue);
      expect(progress.goal, 1);
    });

    test('a goal lowered while sending reaches the account', () async {
      await start();
      await progress.setGoal(3);
      await progress.markDone('a/01');
      final hold = backend.holdActivity = Completer();
      await signIn('A');
      await pumpEventQueue();
      await progress.setGoal(1);
      backend.holdActivity = null;
      hold.complete();
      await pumpEventQueue();
      expect(backend.activity['A'], {(today, 'a/01'): 1});
      expect(backend.goals['A'], 1);
      expect(account.unsent, 0);
    });

    test(
      'the name follows the account, and the newest one here wins',
      () async {
        await start(server: FakeBackend()..names['A'] = 'Rani');
        await signIn('A');
        await account.sync();
        expect(progress.name, 'Rani');
        await progress.setName('Sari');
        await pumpEventQueue();
        expect(backend.names['A'], 'Sari');
        expect(progress.unsentName, isNull);

        backend.failWith = BackendError.offline;
        await progress.setName('');
        await pumpEventQueue();
        expect(
          await account.signOut(),
          isTrue,
          reason: 'only lessons hold back',
        );
        expect(progress.name, '');
      },
    );

    test('the photo comes along to another device', () async {
      await start(server: FakeBackend()..photos['A'] = 'html');
      await signIn('A');
      await account.sync();
      expect(progress.photo, 'html');
      await progress.setPhoto('css');
      await pumpEventQueue();
      expect((backend.photos['A'], progress.photoSent), ('css', true));
      await progress.setPhoto(null);
      await pumpEventQueue();
      expect(backend.photos, {'A': null});
      expect(await account.signOut(), isTrue);

      // The next account neither gets this photo nor loses its own.
      backend.photos['B'] = 'week';
      await signIn('B');
      await account.sync();
      expect((progress.photo, backend.photos['A']), ('week', null));
    });

    test('the frame comes along to another device', () async {
      await start(server: FakeBackend()..frames['A'] = 'garis');
      await signIn('A');
      await account.sync();
      expect(progress.frame, 'garis');
      await progress.setFrame(null);
      await pumpEventQueue();
      expect(backend.frames, {'A': null});
      expect(progress.frameSent, isTrue);
    });

    test('the profile comes along, both ways', () async {
      const there = (role: 'backend', bio: 'Halo', stickers: 'week');
      const here = (role: null, bio: '', stickers: 'week,html');
      await start(server: FakeBackend()..abouts['A'] = there);
      await signIn('A');
      await account.sync();
      expect(progress.about, there);
      await progress.setAbout(here);
      await pumpEventQueue();
      expect(backend.abouts, {'A': here});
      expect(progress.aboutSent, isTrue);
    });

    test('a guest is paid on signing in, each lesson once', () async {
      await start(done: ['a/01', 'a/02']);
      expect(progress.coins, 0);
      await signIn('A');
      await account.sync();
      expect(progress.coins, 12 + 12 + 5);
      await progress.markDone('a/01');
      await account.sync();
      expect(progress.coins, 12 + 12 + 5);
    });

    test('a purchase whose answer got lost is not paid twice', () async {
      await start(
        server: FakeBackend()..coins['A'] = {('goal', '2025-12-31'): 120},
      );
      await signIn('A');
      await account.sync();
      backend.loseAnswer = true;
      await expectLater(
        account.buy(ShopItem.riak),
        throwsA(isA<BackendException>()),
      );
      await account.buy(ShopItem.riak);
      await account.sync();
      expect(progress.coins, 70);
      expect(progress.owns('sticker-riak'), isTrue);
    });

    test('a guest who gave a name keeps it after signing in', () async {
      await start(server: FakeBackend()..names['A'] = 'Rani');
      await progress.setName('Sari');
      await signIn('A');
      await account.sync();
      expect((progress.name, backend.names['A']), ('Sari', 'Sari'));
    });

    for (final part in ['activity', 'goal', 'name']) {
      test('switching accounts while sending the $part keeps the new account '
          'clean', () async {
        await start();
        await signIn('A');
        await account.sync();
        final hold = Completer<void>();
        if (part == 'activity') {
          backend.holdActivity = hold;
          await progress.markDone('a/01');
        } else if (part == 'goal') {
          backend.holdGoal = hold;
          await progress.setGoal(4);
        } else {
          backend.holdName = hold;
          await progress.setName('Rani');
        }
        await pumpEventQueue();
        backend.endSession();
        await account.verifyCode(
          'B@example.com',
          '123456',
          confirmDiscard: (_) async => true,
        );
        backend
          ..holdActivity = null
          ..holdGoal = null
          ..holdName = null;
        hold.complete();
        await pumpEventQueue();
        expect(progress.owner, 'B');
        expect((progress.goal, progress.doneToday), (1, 0));
        expect(backend.activity['B'], isNull);
        expect(backend.goals['B'], isNull);
        expect((progress.name, backend.names['B']), ('', null));
      });
    }
  });
}
