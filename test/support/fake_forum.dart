import 'dart:async';
import 'dart:typed_data';

import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/supabase/forum_backend.dart';

import 'photo.dart';

/// The forum in memory, for one learner. [_network] throws when the server
/// can't be reached.
class FakeForum implements ForumBackend {
  FakeForum(this._network);

  final void Function() _network;
  ForumMe? member;
  DateTime now = DateTime.utc(2026, 12, 26, 6);

  /// Newest last.
  final List<ForumPost> posts = [];
  final Map<int, List<ForumPost>> answers = {};
  final List<(ForumReason, String)> reports = [];
  final Set<String> blockedNames = {};
  final _changed = StreamController<void>.broadcast();
  int _id = 1;

  /// The next thing written is taken in, but its answer gets lost.
  bool loseAnswer = false;

  /// While set, writing waits for it.
  Completer<void>? holdWrite;

  /// Whether a phone hears of changes now.
  bool get heard => _changed.hasListener;

  ForumPost add(
    String author,
    String body, {
    PostKind kind = PostKind.chat,
    int minutesAgo = 0,
    String? photo,
    String? classId,
    String? lessonId,
    int? step,
    String? code,
    String? picture,
  }) {
    final post = ForumPost(
      id: _id++,
      kind: kind,
      author: author,
      photo: photo,
      mine: author == member?.name,
      at: now.subtract(Duration(minutes: minutesAgo)),
      body: body,
      classId: classId,
      lessonId: lessonId,
      step: step,
      code: code,
      picture: picture,
    );
    posts.add(post);
    _changed.add(null);
    return post;
  }

  ForumPost answer(
    ForumPost to,
    String author,
    String body, {
    int minutesAgo = 0,
    String? photo,
  }) {
    final reply = ForumPost(
      id: _id++,
      kind: null,
      author: author,
      photo: photo,
      mine: author == member?.name,
      at: now.subtract(Duration(minutes: minutesAgo)),
      body: body,
    );
    answers.putIfAbsent(to.id, () => []).add(reply);
    _changed.add(null);
    return reply;
  }

  /// A lively forum to look at, with every kind of post.
  void fill() {
    member = (name: 'kamu', canWrite: true, news: false, isPrivate: false);
    people['sinta_b'] = const ForumMember(
      name: 'sinta_b',
      photo: 'perakit',
      about: (
        role: 'frontend',
        bio: 'Suka gambar, sekarang belajar bikin web.',
        stickers: 'firstTile,week,arsitek',
      ),
      bestStreak: 9,
      xp: 60,
      done: {'a/01-one', 'html-basics/01-what-is-html'},
    );
    add(
      'rani_12',
      'Malam semua, baru mulai dari HTML nih.',
      minutesAgo: 1500,
      photo: 'firstTile',
    );
    add('dimas_k', 'Semangat! Kelas pertamanya cepet kok.', minutesAgo: 1494);
    final project = add(
      'sinta_b',
      'Halaman profil pertamaku. Masukannya dong, enaknya ditambah apa?',
      kind: PostKind.project,
      minutesAgo: 600,
      photo: 'perakit',
      classId: 'html-basics',
      code:
          '<h1>Halo, aku Sinta</h1>\n<p>Aku suka <strong>gambar</strong>.</p>',
    );
    answer(
      project,
      'rani_12',
      'Bagus! Coba tambah gambar biar rame.',
      minutesAgo: 540,
      photo: 'firstTile',
    );
    final margin = add(
      'budi99',
      'Kenapa margin atas judulku nggak kelihatan, padahal sudah 40px?',
      kind: PostKind.question,
      minutesAgo: 95,
      classId: 'css-basics',
      picture: _keep(testPhoto),
    );
    answer(
      margin,
      'dimas_k',
      'Cek titik komanya. Aku pernah lupa satu dan barisnya diabaikan.',
      minutesAgo: 80,
    );
    final helped = answer(
      margin,
      'sinta_b',
      'Margin judul bisa menyatu sama kotak di luarnya. Coba kasih padding '
          'di kotaknya.',
      minutesAgo: 62,
      photo: 'perakit',
    );
    _set(margin, helpful: () => helped.id);
    add(
      'sinta_b',
      'Ada yang sudah sampai proyek CSS? Aku baru separuh jalan.',
      minutesAgo: 41,
      photo: 'perakit',
    );
    add(
      'sinta_b',
      'Ternyata seru juga ngatur warna.',
      minutesAgo: 40,
      photo: 'perakit',
    );
    add('kamu', 'Aku masih di HTML. Nyusul ya!', minutesAgo: 22);
    add(
      'rani_12',
      'Bedanya strong sama b apa sih?',
      kind: PostKind.question,
      minutesAgo: 8,
      photo: 'firstTile',
      classId: 'html-basics',
      lessonId: 'html-basics/01-what-is-html',
    );
  }

  void _set(ForumPost post, {required int? Function() helpful}) {
    posts[posts.indexWhere((p) => p.id == post.id)] = _copy(
      post,
      helpful: helpful(),
    );
    _changed.add(null);
  }

  ForumPost _copy(ForumPost p, {int? helpful, bool code = true}) => ForumPost(
    id: p.id,
    kind: p.kind,
    author: p.author,
    photo: p.photo,
    mine: p.author == member?.name,
    at: p.at,
    body: p.body,
    classId: p.classId,
    lessonId: p.lessonId,
    step: p.step,
    code: code ? p.code : null,
    picture: p.picture,
    helpful: helpful ?? p.helpful,
    replies: _shown(answers[p.id]).length,
  );

  List<ForumPost> _shown(List<ForumPost>? all) => [
    for (final p in all ?? const <ForumPost>[])
      if (!blockedNames.contains(p.author)) p,
  ];

  void _joined() {
    _network();
    if (member == null) throw const BackendException(BackendError.notAllowed);
  }

  Future<void> _write(void Function() change) async {
    await holdWrite?.future;
    _joined();
    if (!member!.canWrite) {
      throw const BackendException(BackendError.notAllowed);
    }
    change();
    if (loseAnswer) {
      loseAnswer = false;
      throw const BackendException(BackendError.slow);
    }
  }

  @override
  Future<ForumMe?> me() async {
    _network();
    return member;
  }

  @override
  Future<void> join(String name) async {
    _network();
    if (name == 'admin') throw const BackendException(BackendError.other);
    if (posts.any((p) => p.author == name)) {
      throw const BackendException(BackendError.nameTaken);
    }
    member ??= (name: name, canWrite: true, news: false, isPrivate: false);
  }

  @override
  Future<void> seen() async {
    _joined();
    member = (
      name: member!.name,
      canWrite: member!.canWrite,
      news: false,
      isPrivate: member!.isPrivate,
    );
  }

  @override
  Future<List<ForumPost>> list(
    Set<PostKind> kinds, {
    String? classId,
    int? before,
  }) async {
    _joined();
    return _shown(posts.reversed.toList())
        .where(
          (p) =>
              kinds.contains(p.kind) &&
              (classId == null || p.classId == classId) &&
              (before == null || p.id < before),
        )
        .take(forumPage)
        .map((p) => _copy(p, code: false))
        .toList();
  }

  @override
  Future<ForumPost?> post(int id) async {
    _joined();
    return _shown(posts).where((p) => p.id == id).map(_copy).firstOrNull;
  }

  @override
  Future<List<ForumPost>> replies(int post) async {
    _joined();
    return _shown(answers[post]);
  }

  /// Profiles that say more than a name.
  final Map<String, ForumMember> people = {};

  @override
  Future<ForumMember?> person(String name) async {
    _joined();
    if (blockedNames.contains(name)) return null;
    return people[name] ??
        (name == member!.name || posts.any((p) => p.author == name)
            ? ForumMember(name: name, mine: name == member!.name)
            : null);
  }

  @override
  Future<void> write(
    PostKind kind,
    String body, {
    String? classId,
    String? lessonId,
    int? step,
    String? code,
    Uint8List? photo,
  }) => _write(
    () => add(
      member!.name,
      body,
      kind: kind,
      classId: classId,
      lessonId: lessonId,
      step: step,
      code: code,
      picture: photo == null ? null : _keep(photo),
    ),
  );

  final Map<String, Uint8List> pictures = {};

  String _keep(Uint8List photo) {
    final name = 'photo-${pictures.length}.jpg';
    pictures[name] = photo;
    return name;
  }

  @override
  Future<Uint8List> picture(String name) async {
    _joined();
    return pictures[name] ?? (throw const BackendException(BackendError.gone));
  }

  @override
  Future<void> reply(int post, String body) => _write(
    () => answer(posts.firstWhere((p) => p.id == post), member!.name, body),
  );

  @override
  Future<void> mark(int post, int? reply) async {
    _joined();
    final i = posts.indexWhere((p) => p.id == post), p = posts[i];
    posts[i] = ForumPost(
      id: p.id,
      kind: p.kind,
      author: p.author,
      at: p.at,
      body: p.body,
      classId: p.classId,
      helpful: reply,
    );
    _changed.add(null);
  }

  @override
  Future<void> delete(ForumPost post) async {
    _joined();
    post.kind == null
        ? answers.forEach((_, all) => all.removeWhere((r) => r.id == post.id))
        : posts.removeWhere((p) => p.id == post.id);
    _changed.add(null);
  }

  @override
  Future<void> report(ForumReason reason, ForumPost post) async {
    _joined();
    reports.add((reason, post.body));
  }

  @override
  Future<void> reportMember(ForumReason reason, String name) async {
    _joined();
    reports.add((reason, name));
  }

  @override
  Future<void> block(String name, {required bool blocked}) async {
    _joined();
    blocked ? blockedNames.add(name) : blockedNames.remove(name);
    _changed.add(null);
  }

  @override
  Future<void> setPrivate({required bool on}) async {
    _joined();
    member = (
      name: member!.name,
      canWrite: member!.canWrite,
      news: member!.news,
      isPrivate: on,
    );
  }

  @override
  Future<List<String>> blocked() async {
    _joined();
    return blockedNames.toList();
  }

  @override
  Stream<void> get changes => _changed.stream;
}
