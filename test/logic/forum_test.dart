import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/forum.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/supabase/forum_backend.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late FakeBackend backend;
  late AccountSync account;
  late Forum forum;

  Future<void> settle() => pumpEventQueue();

  Future<void> open({ForumMe? member}) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    backend = FakeBackend(userId: 'a');
    backend.forum.member = member;
    final store = await testStore();
    await store.adopt('a');
    account = AccountSync(store, backend: backend, xpOf: (_) => 10);
    forum = Forum(testCourse(), account);
    await settle();
  }

  const me = (name: 'kamu', canWrite: true, news: false, isPrivate: false);

  test('a name has 3 to 20 small letters, digits or underscores', () {
    for (final name in ['abc', 'rani_12', 'a' * 20]) {
      expect(isForumName(name), isTrue, reason: name);
    }
    for (final name in ['ab', 'a' * 21, 'Rani', 'ra ni', 'rani.b', '']) {
      expect(isForumName(name), isFalse, reason: name);
    }
  });

  test('the place in the forum belongs to the account', () async {
    await open(member: me);
    expect(forum.me, me);
    backend.endSession();
    await settle();
    expect(forum.me, isNull);
    expect(forum.known, isFalse);
  });

  test('news shows after a sync, until the forum was seen', () async {
    await open(member: me);
    backend.forum.member = (
      name: 'kamu',
      canWrite: true,
      news: true,
      isPrivate: false,
    );
    await account.sync();
    await settle();
    expect(forum.news, isTrue);
    await forum.seen();
    expect(forum.news, isFalse);
    expect(backend.forum.member!.news, isFalse);
  });

  test('the server is only listened to while someone looks', () async {
    await open(member: me);
    expect(backend.forum.heard, isFalse);
    final heard = <bool>[];
    final sub = forum.changes.listen(heard.add);
    expect(backend.forum.heard, isTrue);
    backend.forum.add('budi99', 'Halo');
    await settle();
    expect(heard, [false]);
    await sub.cancel();
    expect(backend.forum.heard, isFalse);
  });

  group('a feed', () {
    late Feed feed;
    setUp(() async {
      await open(member: me);
      for (var i = 0; i < 70; i++) {
        backend.forum.add('budi99', 'Pesan $i');
      }
      feed = forum.feed({PostKind.chat});
      await feed.refresh();
    });

    test('grows backwards a page at a time', () async {
      expect(feed.posts, hasLength(30));
      expect(feed.posts!.first.body, 'Pesan 69');
      await feed.older();
      expect(feed.posts, hasLength(60));
      expect(feed.more, isTrue);
      await feed.older();
      expect(feed.posts, hasLength(70));
      expect(feed.more, isFalse);
      expect({for (final p in feed.posts!) p.id}, hasLength(70));
    });

    test('keeps the older posts when something new comes in', () async {
      await feed.older();
      backend.forum.add('budi99', 'Baru');
      await feed.refresh();
      expect(feed.posts!.first.body, 'Baru');
      expect(feed.posts, hasLength(61));
      await feed.refresh(all: true);
      expect(feed.posts, hasLength(30));
    });

    test('keeps what it has without internet, and says so', () async {
      backend.failWith = BackendError.offline;
      await feed.refresh();
      expect(feed.posts, hasLength(30));
      expect(feed.error, BackendError.offline);
      backend.failWith = null;
      await feed.refresh();
      expect(feed.error, isNull);
    });

    test('asked twice at once, it ends up to date', () async {
      final first = feed.refresh();
      backend.forum.add('budi99', 'Baru');
      await Future.wait([first, feed.refresh()]);
      await settle();
      expect(feed.posts!.first.body, 'Baru');
    });
  });
}
