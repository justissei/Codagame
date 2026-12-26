import 'dart:async';

import 'package:flutter/foundation.dart';

import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import 'content.dart';
import 'sync.dart';

final _nameShape = RegExp(r'^[a-z0-9_]{3,20}$');
bool isForumName(String name) => _nameShape.hasMatch(name);

const maxMessage = 500;
const maxQuestion = 1000;

/// The learner's own place in the forum, and what they do there.
class Forum extends ChangeNotifier {
  Forum(this.course, this.account) {
    _user = account.user;
    account.addListener(_accountChanged);
    account.synced.listen((_) => refreshMe());
    unawaited(refreshMe());
  }

  final Course course;
  final AccountSync account;
  String? _user;

  /// Null before joining, and until [known].
  ForumMe? me;
  bool known = false;

  /// Why [me] could not be asked.
  BackendError? error;

  ForumBackend get _server => account.forum!;

  /// Whether a reply waits that the learner has not seen.
  bool get news => me?.news ?? false;

  void _accountChanged() {
    if (account.user == _user) return;
    _user = account.user;
    me = null;
    known = false;
    error = null;
    notifyListeners();
    unawaited(refreshMe());
  }

  Future<void> refreshMe() async {
    final user = _user;
    if (user == null) return;
    try {
      final now = await _server.me();
      if (_user != user) return;
      me = now;
      known = true;
      error = null;
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      if (_user != user) return;
      error = e.error;
    }
    notifyListeners();
  }

  Future<void> join(String name) async {
    await _server.join(name);
    await refreshMe();
  }

  /// The replies so far have been seen. Failing only leaves the mark on.
  Future<void> seen() async {
    if (_user == null || me == null) return;
    if (me case (:final name, :final canWrite, news: true, :final isPrivate)) {
      me = (name: name, canWrite: canWrite, news: false, isPrivate: isPrivate);
      notifyListeners();
    }
    try {
      await _server.seen();
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
    }
  }

  /// Fires when lists are out of date: true when also their older posts are.
  Stream<bool> get changes => _changes.stream;

  StreamSubscription<void>? _remote;
  late final StreamController<bool> _changes = StreamController.broadcast(
    onListen: () =>
        _remote = account.forum?.changes.listen((_) => _changes.add(false)),
    onCancel: () => _remote?.cancel(),
  );

  /// After a failure too, because only the answer may have been lost.
  Future<void> _change(Future<void> request, {bool all = false}) =>
      request.whenComplete(() => _changes.add(all));

  Feed feed(Set<PostKind> kinds, {String? classId}) =>
      Feed((before) => _server.list(kinds, classId: classId, before: before));

  Future<ForumPost?> post(int id) => _server.post(id);
  Future<List<ForumPost>> replies(int post) => _server.replies(post);

  Future<ForumMember?> person(String name) => _server.person(name);

  Future<void> say(String body) => _change(_server.write(PostKind.chat, body));

  Future<void> ask(
    String body,
    Chapter chapter, {
    Lesson? lesson,
    int? step,
    String? code,
    Uint8List? photo,
  }) => _change(
    _server.write(
      PostKind.question,
      body,
      classId: chapter.id,
      lessonId: lesson?.id,
      step: step,
      code: code,
      photo: photo,
    ),
  );

  Future<Uint8List> picture(String name) => _server.picture(name);

  Future<void> show(String body, Chapter chapter, String code) => _change(
    _server.write(PostKind.project, body, classId: chapter.id, code: code),
  );

  Future<void> reply(ForumPost to, String body) =>
      _change(_server.reply(to.id, body));

  /// Marks [reply] as the one that helped, or takes the mark away.
  Future<void> mark(ForumPost question, ForumPost reply) => _change(
    _server.mark(question.id, question.helpful == reply.id ? null : reply.id),
  );

  Future<void> delete(ForumPost post) =>
      _change(_server.delete(post), all: true);

  /// The third report hides a text.
  Future<void> report(ForumReason reason, ForumPost post) =>
      _change(_server.report(reason, post), all: true);

  Future<void> reportMember(ForumReason reason, String name) =>
      _server.reportMember(reason, name);

  Future<void> block(String name, {required bool blocked}) =>
      _change(_server.block(name, blocked: blocked), all: true);

  /// Asks afterwards what the server has, also when only the answer got lost.
  Future<void> setPrivate({required bool on}) =>
      _server.setPrivate(on: on).whenComplete(refreshMe);

  Future<List<String>> blocked() => _server.blocked();

  /// The class and lesson a post is about. This app may be older than the
  /// phone it was written on, and not know them.
  String placeOf(ForumPost post) => [
    classOf(post)?.title ?? 'Kelas lain',
    ?lessonOf(post)?.title,
  ].join(' · ');

  Chapter? classOf(ForumPost post) =>
      course.chapters.where((c) => c.id == post.classId).firstOrNull;

  Lesson? lessonOf(ForumPost post) => post.lessonId == null
      ? null
      : classOf(post)?.lessons.where((l) => l.id == post.lessonId).firstOrNull;

  /// What a project runs as: its class's mini project, with this code in it.
  CodeProgram? programOf(ForumPost post) => switch (post.code) {
    final code? when post.kind == PostKind.project =>
      classOf(post)?.lessons
          .where((l) => l.isProject)
          .firstOrNull
          ?.steps
          .whereType<CodeEditStep>()
          .lastOrNull
          ?.programFor([code]),
    _ => null,
  };
}

/// Posts, newest first, that grow backwards a page at a time.
class Feed extends ChangeNotifier {
  Feed(this._fetch);

  final Future<List<ForumPost>> Function(int? before) _fetch;

  /// Null until the first page is there.
  List<ForumPost>? posts;

  /// Whether there are older ones.
  bool more = false;
  bool loadingOlder = false;

  /// What the last request ran into; [posts] may be out of date then.
  BackendError? error;

  bool _running = false, _again = false, _all = false, _closed = false;

  /// Fetches the newest page. The older posts stay, unless [all].
  Future<void> refresh({bool all = false}) async {
    _all |= all;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    do {
      _again = false;
      try {
        final fresh = await _fetch(null);
        final full = fresh.length == forumPage;
        final older = [
          if (full && !_all)
            for (final post in posts ?? const <ForumPost>[])
              if (post.id < fresh.last.id) post,
        ];
        _all = false;
        if (older.isEmpty) more = full;
        posts = [...fresh, ...older];
        error = null;
      } on BackendException catch (e) {
        debugPrint('Forum: $e');
        error = e.error;
      }
      if (_closed) return;
      notifyListeners();
    } while (_again);
    _running = false;
  }

  Future<void> older() async {
    final last = posts?.lastOrNull?.id;
    if (last == null || loadingOlder) return;
    loadingOlder = true;
    notifyListeners();
    try {
      final page = await _fetch(last);
      // Unless a refresh cut the list in the meantime.
      if (posts?.lastOrNull?.id == last) {
        posts = [...posts!, ...page];
        more = page.length == forumPage;
      }
      error = null;
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      error = e.error;
    }
    loadingOlder = false;
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
