import 'package:flutter/foundation.dart';

import 'content.dart';
import 'stickers.dart';

enum PostKind { chat, question, project }

/// Something written in the forum. A reply is a post without replies.
class ForumPost {
  const ForumPost({
    required this.id,
    this.kind = PostKind.chat,
    required this.author,
    this.photo,
    this.mine = false,
    required this.at,
    required this.body,
    this.chapter,
    this.lesson,
    this.program,
    this.replies = const [],
    this.helpful,
  });

  final int id;
  final PostKind kind;
  final String author;
  final Sticker? photo;
  final bool mine;
  final DateTime at;
  final String body;

  /// The class a question or project belongs to, and the lesson if any.
  final Chapter? chapter;
  final Lesson? lesson;

  /// The code of a project.
  final CodeProgram? program;
  final List<ForumPost> replies;

  /// The id of the reply that the asker marked as helpful.
  final int? helpful;

  ForumPost _with({List<ForumPost>? replies, int? Function()? helpful}) =>
      ForumPost(
        id: id,
        kind: kind,
        author: author,
        photo: photo,
        mine: mine,
        at: at,
        body: body,
        chapter: chapter,
        lesson: lesson,
        program: program,
        replies: replies ?? this.replies,
        helpful: helpful == null ? this.helpful : helpful(),
      );
}

/// The forum with made-up posts, to look at its screens.
/// shortcut: nothing is sent or kept, until the forum has its tables.
class Forum extends ChangeNotifier {
  Forum.sample(Course course, this._now) {
    DateTime ago(int minutes) => _now().subtract(Duration(minutes: minutes));
    final html = course.chapters.first;
    final css = course.chapters.elementAtOrNull(1) ?? html;
    _posts = [
      ForumPost(
        id: _id++,
        author: 'rani_12',
        photo: Sticker.values.first,
        at: ago(1500),
        body: 'Malam semua, baru mulai dari HTML nih.',
      ),
      ForumPost(
        id: _id++,
        author: 'dimas_k',
        at: ago(1494),
        body: 'Semangat! Kelas pertamanya cepet kok.',
      ),
      ForumPost(
        id: _id++,
        kind: PostKind.project,
        author: 'sinta.b',
        photo: Sticker.values[5],
        at: ago(600),
        body:
            'Halaman profil pertamaku. Masukannya dong, enaknya ditambah apa?',
        chapter: html,
        program: const CodeProgram(
          language: 'html',
          code:
              '<h1>Halo, aku Sinta</h1>\n'
              '<p>Aku suka <strong>menggambar</strong>.</p>\n'
              '<h2>Yang lagi aku pelajari</h2>\n'
              '<ul>\n  <li>HTML</li>\n  <li>Cat air</li>\n</ul>',
        ),
        replies: [
          ForumPost(
            id: _id++,
            author: 'rani_12',
            photo: Sticker.values.first,
            at: ago(540),
            body: 'Bagus! Coba tambah gambar biar rame.',
          ),
        ],
      ),
      ForumPost(
        id: _id++,
        kind: PostKind.question,
        author: 'budi99',
        at: ago(95),
        body: 'Kenapa margin atas judulku nggak kelihatan, padahal sudah 40px?',
        chapter: css,
        replies: [
          ForumPost(
            id: _id++,
            author: 'dimas_k',
            at: ago(80),
            body: 'Cek titik komanya. Aku pernah lupa satu dan barisnya diabaikan.',
          ),
          ForumPost(
            id: _id++,
            author: 'sinta.b',
            photo: Sticker.values[5],
            at: ago(62),
            body:
                'Margin judul bisa menyatu sama kotak di luarnya. Coba kasih '
                'padding di kotaknya.',
          ),
        ],
        helpful: _id - 1,
      ),
      ForumPost(
        id: _id++,
        author: 'sinta.b',
        photo: Sticker.values[5],
        at: ago(41),
        body: 'Ada yang sudah sampai proyek CSS? Aku baru separuh jalan.',
      ),
      ForumPost(
        id: _id++,
        author: 'sinta.b',
        photo: Sticker.values[5],
        at: ago(40),
        body: 'Ternyata seru juga ngatur warna.',
      ),
      ForumPost(
        id: _id++,
        author: _me,
        mine: true,
        at: ago(22),
        body: 'Aku masih di HTML. Nyusul ya!',
      ),
      ForumPost(
        id: _id++,
        kind: PostKind.question,
        author: 'rani_12',
        photo: Sticker.values.first,
        at: ago(8),
        body: 'Bedanya strong sama b apa sih?',
        chapter: html,
        lesson: html.lessons.first,
      ),
    ];
  }

  static const _me = 'kamu';

  final DateTime Function() _now;
  late List<ForumPost> _posts;
  int _id = 1;

  /// Chat messages, with the questions between them.
  List<ForumPost> get chat => [
    for (final p in _posts)
      if (p.kind != PostKind.project) p,
  ];

  /// Newest first.
  List<ForumPost> of(PostKind kind, [Chapter? chapter]) => [
    for (final p in _posts.reversed)
      if (p.kind == kind && (chapter == null || p.chapter == chapter)) p,
  ];

  ForumPost? byId(int? id) => _posts.where((p) => p.id == id).firstOrNull;

  ForumPost _write(
    String body, {
    PostKind kind = PostKind.chat,
    Chapter? chapter,
    CodeProgram? program,
  }) => ForumPost(
    id: _id++,
    kind: kind,
    author: _me,
    mine: true,
    at: _now(),
    body: body,
    chapter: chapter,
    program: program,
  );

  void say(String body) => _set([..._posts, _write(body)]);

  void ask(String body, Chapter chapter) => _set([
    ..._posts,
    _write(body, kind: PostKind.question, chapter: chapter),
  ]);

  void show(String body, Chapter chapter, CodeProgram program) => _set([
    ..._posts,
    _write(body, kind: PostKind.project, chapter: chapter, program: program),
  ]);

  void reply(ForumPost to, String body) =>
      _change(to._with(replies: [...to.replies, _write(body)]));

  /// Marks [reply] as the helpful one, or takes the mark away.
  void mark(ForumPost question, ForumPost reply) => _change(
    question._with(
      helpful: () => question.helpful == reply.id ? null : reply.id,
    ),
  );

  void _change(ForumPost post) =>
      _set([for (final p in _posts) p.id == post.id ? post : p]);

  void _set(List<ForumPost> posts) {
    _posts = posts;
    notifyListeners();
  }
}
