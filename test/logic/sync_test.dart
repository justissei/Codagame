import 'dart:async';

import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';

final _t = DateTime.utc(2026, 1, 1);

Future<bool> _neverAsked(int unsent) async => fail('must not ask');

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
      int? asked;
      final ok = await account.verifyCode(
        'B@example.com',
        '123456',
        confirmDiscard: (n) async {
          asked = n;
          return false;
        },
      );
      expect(asked, 1);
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
}
