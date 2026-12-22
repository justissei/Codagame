import 'dart:convert';

import 'package:codagame/store/progress_store.dart';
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
    test('adds what is missing and keeps what is here', () async {
      final store = await _load();
      await store.markDone('a/01');
      var calls = 0;
      store.addListener(() => calls++);
      await store.mergeRemote([
        (lessonId: 'a/01', completedAt: _t2),
        (lessonId: 'a/02', completedAt: _t2),
      ]);
      expect(store.done, {'a/01', 'a/02'});
      expect(store.unsent, [(lessonId: 'a/01', completedAt: _t1)]);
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
    });
  });
}
