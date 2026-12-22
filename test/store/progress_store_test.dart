import 'package:codagame/store/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts empty', () async {
    final store = await ProgressStore.load();
    expect(store.done, isEmpty);
    expect(store.isDone('a/01'), isFalse);
  });

  test('markDone stores and notifies once', () async {
    final store = await ProgressStore.load();
    var calls = 0;
    store.addListener(() => calls++);
    await store.markDone('a/01');
    await store.markDone('a/01');
    expect(store.isDone('a/01'), isTrue);
    expect(calls, 1);
  });

  test('persists across store instances', () async {
    await (await ProgressStore.load()).markDone('a/01');
    final again = ProgressStore(await SharedPreferences.getInstance());
    expect(again.done, {'a/01'});
  });
}
