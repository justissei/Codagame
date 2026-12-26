import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'forum_backend.dart';

/// The forum's tables are closed; everything goes through functions that keep
/// to its rules.
class SupabaseForum implements ForumBackend {
  SupabaseForum(this._client, this._call);

  final SupabaseClient _client;

  /// Runs a request with the time limit and errors of the account server.
  final Future<T> Function<T>(Future<T> Function() request, {Duration limit})
  _call;

  /// A row in the wrong form counts as a server error.
  Future<List<T>> _rows<T>(
    String function,
    T Function(Map<String, Object?> row) parse, [
    Map<String, Object?>? params,
  ]) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(function, params: params);
    return rows.cast<Map<String, Object?>>().map(parse).toList();
  });

  Future<void> _do(String function, [Map<String, Object?>? params]) =>
      _call(() => _client.rpc<void>(function, params: params));

  @override
  Future<ForumMe?> me() async =>
      (await _rows('forum_me', parseForumMe)).firstOrNull;

  @override
  Future<void> join(String name) => _do('forum_join', {'new_name': name});

  @override
  Future<void> seen() => _do('forum_seen');

  @override
  Future<List<ForumPost>> list(
    Set<PostKind> kinds, {
    String? classId,
    int? before,
  }) => _rows('forum_list', parseForumPost, {
    'kinds': [for (final kind in kinds) kind.name],
    'in_class': classId,
    'before': before,
  });

  @override
  Future<ForumPost?> post(int id) async =>
      (await _rows('forum_list', parseForumPost, {'only_id': id})).firstOrNull;

  @override
  Future<List<ForumPost>> replies(int post) =>
      _rows('forum_answers', parseForumReply, {'post': post});

  @override
  Future<ForumMember?> person(String name) async => (await _rows(
    'forum_member',
    parseForumMember,
    {'member': name},
  )).firstOrNull;

  @override
  Future<void> write(
    PostKind kind,
    String body, {
    String? classId,
    String? lessonId,
    int? step,
    String? code,
    Uint8List? photo,
  }) async {
    String? picture;
    if (photo != null) {
      final name = picture = _photoName();
      await _call(
        () => _photos.uploadBinary(
          name,
          photo,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        ),
        limit: const Duration(seconds: 30),
      );
    }
    try {
      await _do('forum_post', {
        'kind': kind.name,
        'body': _clean(body),
        'class_id': classId,
        'lesson_id': lessonId,
        'step': step,
        'code': code == null ? null : _clean(code),
        'picture': picture,
      });
    } on BackendException catch (e) {
      // Without an answer the question may stand there, photo and all.
      final refused =
          e.error != BackendError.slow && e.error != BackendError.offline;
      if (picture != null && refused) {
        unawaited(_removePhoto(picture).catchError((Object _) {}));
      }
      rethrow;
    }
  }

  StorageFileApi get _photos => _client.storage.from('forum-photos');

  Future<void> _removePhoto(String name) => _call(() => _photos.remove([name]));

  /// A random UUID, as the bucket asks for.
  static String _photoName() {
    final random = Random.secure();
    String hex(int length) =>
        [for (var i = 0; i < length; i++) random.nextInt(16).toRadixString(16)]
            .join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}.jpg';
  }

  @override
  Future<Uint8List> picture(String name) => _call(() => _photos.download(name));

  @override
  Future<void> reply(int post, String body) =>
      _do('forum_reply', {'post': post, 'body': _clean(body)});

  @override
  Future<void> mark(int post, int? reply) =>
      _do('forum_mark', {'post': post, 'reply': reply});

  @override
  Future<void> delete(ForumPost post) async {
    // First, because afterwards nothing knows its name any more.
    if (post.picture case final name?) await _removePhoto(name);
    await _do('forum_delete', _named(post));
  }

  @override
  Future<void> report(ForumReason reason, ForumPost post) =>
      _do('forum_report', {'reason': reason.name, ..._named(post)});

  @override
  Future<void> reportMember(ForumReason reason, String name) =>
      _do('forum_report', {'reason': reason.name, 'member': name});

  @override
  Future<void> block(String name, {required bool blocked}) =>
      _do('forum_block', {'member': name, 'blocked': blocked});

  @override
  Future<void> setPrivate({required bool on}) =>
      _do('forum_set_private', {'is_on': on});

  @override
  Future<List<String>> blocked() => _call(() async {
    final names = await _client.rpc<List<dynamic>>('forum_blocked');
    return names.cast<String>().toList();
  });

  RealtimeChannel? _channel;

  @override
  late final Stream<void> changes = _changes.stream;

  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _channel =
        _client.channel(
            'forum',
            opts: const RealtimeChannelConfig(private: true),
          )
          ..onBroadcast(event: 'changed', callback: (_) => _changes.add(null))
          ..subscribe((status, error) {
            // Something may have changed while there was no connection.
            if (status == RealtimeSubscribeStatus.subscribed) {
              _changes.add(null);
            } else if (error != null) {
              debugPrint('The forum is not live: $error');
            }
          }),
    onCancel: () async {
      final channel = _channel;
      _channel = null;
      if (channel != null) await _client.removeChannel(channel);
    },
  );

  static Map<String, Object?> _named(ForumPost post) => {
    post.kind == null ? 'reply' : 'post': post.id,
  };

  /// The tables refuse NUL.
  static String _clean(String s) => s.replaceAll('\u0000', '');
}

@visibleForTesting
ForumMe parseForumMe(Map<String, Object?> row) => switch (row) {
  {
    'name': final String name,
    'can_write': final bool canWrite,
    'news': final bool news,
    'is_private': final bool isPrivate,
  } =>
    (name: name, canWrite: canWrite, news: news, isPrivate: isPrivate),
  _ => throw const FormatException('bad forum_me row'),
};

@visibleForTesting
ForumPost parseForumPost(Map<String, Object?> row) => switch (row) {
  {
    'id': final int id,
    'kind': final String kind,
    'author': final String author,
    'photo': final String? photo,
    'frame': final String? frame,
    'mine': final bool mine,
    'created_at': final String at,
    'body': final String body,
    'class_id': final String? classId,
    'lesson_id': final String? lessonId,
    'step': final int? step,
    'code': final String? code,
    'helpful': final int? helpful,
    'replies': final int replies,
    'picture': final String? picture,
  }
      when PostKind.values.any((k) => k.name == kind) =>
    ForumPost(
      id: id,
      kind: PostKind.values.byName(kind),
      author: author,
      photo: photo,
      frame: frame,
      mine: mine,
      at: DateTime.parse(at).toUtc(),
      body: body,
      classId: classId,
      lessonId: lessonId,
      step: step,
      code: code,
      picture: picture,
      helpful: helpful,
      replies: replies,
    ),
  _ => throw const FormatException('bad forum_list row'),
};

@visibleForTesting
ForumPost parseForumReply(Map<String, Object?> row) => switch (row) {
  {
    'id': final int id,
    'author': final String author,
    'photo': final String? photo,
    'frame': final String? frame,
    'mine': final bool mine,
    'created_at': final String at,
    'body': final String body,
  } =>
    ForumPost(
      id: id,
      kind: null,
      author: author,
      photo: photo,
      frame: frame,
      mine: mine,
      at: DateTime.parse(at).toUtc(),
      body: body,
    ),
  _ => throw const FormatException('bad forum_answers row'),
};

@visibleForTesting
ForumMember parseForumMember(Map<String, Object?> row) => switch (row) {
  {
    'name': final String name,
    'mine': final bool mine,
    'photo': final String? photo,
    'frame': final String? frame,
    'role': final String? role,
    'bio': final String bio,
    'stickers': final String stickers,
    'best_streak': final int bestStreak,
    'xp': final int xp,
    'done': final List<dynamic> done,
    'boxes': final List<dynamic> boxes,
    'is_private': final bool isPrivate,
  }
      when [...done, ...boxes].every((id) => id is String) =>
    ForumMember(
      name: name,
      mine: mine,
      photo: photo,
      frame: frame,
      about: (role: role, bio: bio, stickers: stickers),
      bestStreak: bestStreak,
      xp: xp,
      done: {...done.cast<String>()},
      openedBoxes: {...boxes.cast<String>()},
      isPrivate: isPrivate,
    ),
  _ => throw const FormatException('bad forum_member row'),
};
