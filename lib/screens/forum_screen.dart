import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/forum.dart';
import '../store/progress_store.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import '../theme/palette.dart';
import '../widgets/app_sheet.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/forum_actions.dart';
import '../widgets/forum_gate.dart';
import '../widgets/forum_parts.dart';
import '../widgets/pill_switch.dart';
import '../widgets/swipe_tabs.dart';
import '../widgets/tap_row.dart';

/// Forum, in three parts: the public chat, the questions of every class and
/// the mini projects people show.
class ForumScreen extends StatelessWidget {
  const ForumScreen({
    super.key,
    required this.progress,
    required this.forum,
    this.part = PostKind.chat,
  });

  final ProgressStore progress;
  final Forum forum;

  /// The part that opens first.
  final PostKind part;

  @override
  Widget build(BuildContext context) => ForumGate(
    forum: forum,
    builder: (_) => _Forum(progress: progress, forum: forum, part: part),
  );
}

class _Forum extends StatefulWidget {
  const _Forum({
    required this.progress,
    required this.forum,
    required this.part,
  });

  final ProgressStore progress;
  final Forum forum;
  final PostKind part;

  @override
  State<_Forum> createState() => _ForumState();
}

class _ForumState extends State<_Forum> {
  late PostKind _part = widget.part;

  /// Whose questions show; null for every class.
  Chapter? _class;

  late final Map<PostKind, Feed> _feeds;
  late final StreamSubscription<bool> _changes;
  final _chatScroll = ScrollController();

  Forum get forum => widget.forum;
  DateTime get _now => widget.progress.now;
  Feed get _feed => _feeds[_part]!;

  @override
  void initState() {
    super.initState();
    _feeds = {
      PostKind.chat: forum.feed({PostKind.chat, PostKind.question}),
      PostKind.question: forum.feed({PostKind.question}),
      PostKind.project: forum.feed({PostKind.project}),
    };
    // The other parts are asked for again when they come into view.
    _changes = forum.changes.listen((all) {
      if (all) {
        for (final feed in _feeds.values) {
          if (feed != _feed && feed.posts != null) feed.refresh(all: true);
        }
      }
      _feed.refresh(all: all);
    });
    _feed.refresh();
    // Not during this build: Beranda listens.
    scheduleMicrotask(forum.seen);
  }

  @override
  void dispose() {
    // Also what came in while it was open.
    scheduleMicrotask(forum.seen);
    _changes.cancel();
    for (final feed in _feeds.values) {
      feed.dispose();
    }
    _chatScroll.dispose();
    super.dispose();
  }

  void _open(PostKind part) {
    setState(() => _part = part);
    _feed.refresh();
  }

  void _filter(Chapter? chapter) {
    final old = _feeds[PostKind.question]!;
    setState(() {
      _class = chapter;
      _feeds[PostKind.question] = forum.feed({
        PostKind.question,
      }, classId: chapter?.id);
    });
    _feed.refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) => ForumPage(
    title: 'Forum',
    action: IconButton(
      icon: const Icon(Icons.info_outline),
      tooltip: 'Aturan forum',
      onPressed: () => showForumRules(context, forum),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: PillSwitch(
            options: const {
              PostKind.chat: 'Chat',
              PostKind.question: 'Tanya',
              PostKind.project: 'Project',
            },
            chosen: _part,
            onChanged: _open,
          ),
        ),
        Expanded(
          child: SwipeTabs(
            index: _part.index,
            onSwipe: (i) => _open(PostKind.values[i]),
            children: [
              for (final part in PostKind.values)
                ListenableBuilder(
                  listenable: _feeds[part]!,
                  builder: (context, _) => switch (part) {
                    PostKind.chat => _chat(context),
                    PostKind.question => _questions(context),
                    PostKind.project => _projects(context),
                  },
                ),
            ],
          ),
        ),
      ],
    ),
  );

  /// [list] once [feed] has something to show, or what stands in for it.
  Widget _loaded(Feed feed, Widget Function(List<ForumPost> posts) list) {
    if (feed.posts case final posts?) return list(posts);
    return feed.error != null
        ? ForumTrouble(feed.error!, onRetry: feed.refresh)
        : const ForumLoading();
  }

  /// Goes after the oldest post of [feed].
  Widget _older(Feed feed) => !feed.more
      ? const SizedBox.shrink()
      : Center(
          child: TextButton(
            onPressed: feed.loadingOlder ? null : feed.older,
            child: Text(
              feed.loadingOlder
                  ? 'Memuat...'
                  : feed.error != null
                  ? 'Gagal dimuat. Coba lagi'
                  : 'Lihat yang lebih lama',
            ),
          ),
        );

  /// Instead of the ways to write, when the owner took that away.
  Widget _writing(Widget child) => forum.me!.canWrite
      ? child
      : Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Text(
            'Izin menulismu dicabut karena melanggar aturan forum. Kamu masih '
            'bisa membaca.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );

  Widget _chat(BuildContext context) {
    final feed = _feeds[PostKind.chat]!;
    String day(ForumPost p) {
      final at = p.at.toLocal(), now = _now.toLocal();
      final days = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
      return switch (days) {
        0 => 'Hari ini',
        1 => 'Kemarin',
        _ => '$days hari lalu',
      };
    }

    bool together(ForumPost? a, ForumPost? b) =>
        a != null &&
        b != null &&
        a.kind == PostKind.chat &&
        b.kind == PostKind.chat &&
        a.author == b.author &&
        day(a) == day(b);

    Widget list(List<ForumPost> posts) => posts.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Belum ada yang ngobrol. Sapa duluan, yuk.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        : ListView.builder(
            controller: _chatScroll,
            // Starts at the newest, at the bottom.
            reverse: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            itemCount: posts.length + 1,
            itemBuilder: (context, i) {
              if (i == posts.length) return _older(feed);
              final post = posts[i];
              final before = posts.elementAtOrNull(i + 1);
              final after = i == 0 ? null : posts[i - 1];
              final first = !together(before, post);
              return Column(
                key: ValueKey(post.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (before == null || day(before) != day(post))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        day(post),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.only(top: first ? 12 : 2),
                    child: post.kind == PostKind.question
                        ? QuestionCard(
                            post,
                            place: forum.placeOf(post),
                            now: _now,
                          )
                        : Bubble(
                            post,
                            first: first,
                            last: !together(post, after),
                            when: forumClock(post.at),
                            onTap: () => showPostActions(context, forum, post),
                          ),
                  ),
                ],
              );
            },
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _loaded(feed, list)),
        _writing(
          Composer(
            hint: 'Tulis pesan',
            onSend: (body) async {
              await forum.say(body);
              if (_chatScroll.hasClients) _chatScroll.jumpTo(0);
            },
          ),
        ),
      ],
    );
  }

  Widget _questions(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    final feed = _feeds[PostKind.question]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: TapCard(
            label: 'Kelas: ${_class?.title ?? 'Semua kelas'}. Ganti',
            onTap: () async {
              final picked = await _pickClass(context, all: true);
              if (picked != null && mounted) _filter(picked.chapter);
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _class?.title ?? 'Semua kelas',
                    style: text.bodyMedium,
                  ),
                ),
                Icon(Icons.expand_more, color: p.inkMuted),
              ],
            ),
          ),
        ),
        Expanded(
          child: _loaded(
            feed,
            (posts) => _cards(
              feed,
              posts,
              empty: _class == null
                  ? 'Belum ada pertanyaan. Kamu boleh jadi yang pertama.'
                  : 'Belum ada pertanyaan di kelas ini. Kamu boleh jadi yang '
                        'pertama.',
              card: (post) =>
                  QuestionCard(post, place: forum.placeOf(post), now: _now),
            ),
          ),
        ),
        _writing(_BottomButton('Tulis pertanyaan', () => _write(context))),
      ],
    );
  }

  Widget _projects(BuildContext context) {
    final feed = _feeds[PostKind.project]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _loaded(
            feed,
            (posts) => _cards(
              feed,
              posts,
              empty:
                  'Belum ada project. Mini proyek yang sudah kamu selesaikan '
                  'bisa dipamerkan di sini.',
              card: (post) =>
                  _ProjectCard(post, place: forum.placeOf(post), now: _now),
            ),
          ),
        ),
        _writing(_BottomButton('Pamerkan project', () => _show(context))),
      ],
    );
  }

  Widget _cards(
    Feed feed,
    List<ForumPost> posts, {
    required String empty,
    required Widget Function(ForumPost post) card,
  }) => ListView.builder(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
    itemCount: posts.length + 1,
    itemBuilder: (context, i) => i < posts.length
        ? Padding(
            key: ValueKey(posts[i].id),
            padding: const EdgeInsets.only(bottom: 12),
            child: card(posts[i]),
          )
        : posts.isEmpty
        ? Text(empty, style: Theme.of(context).textTheme.bodyMedium)
        : _older(feed),
  );

  /// The class picked from a sheet, null when it was closed. "Semua kelas" is
  /// a pick without a class.
  Future<({Chapter? chapter})?> _pickClass(
    BuildContext context, {
    bool all = false,
  }) async {
    ({Chapter? chapter})? picked;
    await showAppSheet(
      context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetTitle('Pilih kelas'),
            for (final c in [if (all) null, ...forum.course.chapters])
              SheetRow(c?.title ?? 'Semua kelas', () {
                picked = (chapter: c);
                Navigator.pop(context);
              }),
          ],
        ),
      ),
    );
    return picked;
  }

  Future<void> _write(BuildContext context) async {
    final chapter = _class ?? (await _pickClass(context))?.chapter;
    if (chapter == null || !context.mounted) return;
    await showAppSheet(
      context,
      enableDrag: false,
      builder: (_) => _WriteSheet(
        title: 'Tanya soal ${chapter.title}',
        note: 'Pertanyaanmu juga muncul di Chat.',
        field: 'Pertanyaanmu',
        button: 'Kirim pertanyaan',
        often: 'Sehari maksimal 5 pertanyaan. Lanjut besok, ya.',
        onSend: (body) => forum.ask(body, chapter),
      ),
    );
  }

  Future<void> _show(BuildContext context) => showAppSheet(
    context,
    builder: (sheet) {
      final text = Theme.of(sheet).textTheme;
      final done = [
        for (final c in forum.course.chapters)
          for (final l in c.lessons)
            if (l.isProject && widget.progress.isDone(l.id)) (c, l),
      ];
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetTitle('Pilih mini proyek'),
            if (done.isEmpty)
              Text(
                'Mini proyek yang sudah kamu selesaikan muncul di sini. Tiap '
                'kelas punya satu di akhirnya.',
                style: text.bodyMedium,
              ),
            for (final (chapter, lesson) in done)
              if (widget.progress.draftOf(lesson.id) case final code?)
                SheetRow(lesson.title, () {
                  Navigator.pop(sheet);
                  _describe(context, chapter, lesson, code);
                })
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${lesson.title}: kodenya nggak ada di HP ini. Buka lagi '
                    'proyeknya dan tulis di sini kalau mau memamerkannya.',
                    style: text.bodySmall,
                  ),
                ),
          ],
        ),
      );
    },
  );

  Future<void> _describe(
    BuildContext context,
    Chapter chapter,
    Lesson lesson,
    String code,
  ) => showAppSheet(
    context,
    enableDrag: false,
    builder: (_) => _WriteSheet(
      title: lesson.title,
      note:
          'Semua orang di forum bisa melihat kodenya. Ganti dulu nama asli, '
          'alamat, dan nomor HP kalau ada di halamanmu.',
      field: 'Ceritakan project-mu',
      button: 'Pamerkan project',
      often: 'Sehari maksimal 3 project. Lanjut besok, ya.',
      onSend: (body) => forum.show(body, chapter, code),
    ),
  );
}

class _BottomButton extends StatelessWidget {
  const _BottomButton(this.name, this.onPressed);

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: FilledButton(onPressed: onPressed, child: Text(name)),
  );
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard(this.post, {required this.place, required this.now});

  final ForumPost post;
  final String place;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    return TapCard(
      label:
          'Project ${post.author}, $place, ${ago(post.at, now)}. ${post.body} '
          '${replyCount(post)}',
      padding: const EdgeInsets.all(16),
      onTap: () => context.push('/forum/post/${post.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              AuthorPhoto(post),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.author, style: text.bodyMedium),
                    Text(
                      '$place · ${ago(post.at, now)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: p.inkMuted),
            ],
          ),
          Text(post.body, style: text.bodyMedium),
          Text(replyCount(post), style: text.bodySmall),
        ],
      ),
    );
  }
}

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({
    required this.title,
    required this.note,
    required this.field,
    required this.button,
    required this.often,
    required this.onSend,
  });

  final String title;
  final String note;
  final String field;
  final String button;

  /// Said when today's limit is reached.
  final String often;
  final Future<void> Function(String body) onSend;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  final _text = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      await widget.onSend(_text.text.trim());
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      problem = forumProblem(e.error, often: widget.often);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sent = problem == null;
      _error = problem;
    });
    if (_sent) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final written = _text.text.trim().isNotEmpty;
    return ConfirmLeave(
      active: written && !_busy && !_sent,
      title: 'Buang tulisan ini?',
      message: () => 'Tulisanmu belum terkirim dan akan hilang.',
      leave: 'Buang',
      onLeave: () => Navigator.pop(context),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SheetTitle(widget.title),
            Text(widget.note, style: text.bodySmall),
            TextField(
              controller: _text,
              autofocus: true,
              readOnly: _busy,
              minLines: 3,
              maxLines: 8,
              maxLength: maxQuestion,
              textCapitalization: TextCapitalization.sentences,
              style: text.bodyMedium,
              decoration: InputDecoration(
                labelText: widget.field,
                alignLabelWithHint: true,
              ),
            ),
            if (_error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: text.bodyMedium!.copyWith(
                    color: Theme.of(context).extension<Palette>()!.error,
                  ),
                ),
              ),
            FilledButton(
              onPressed: written && !_busy ? _send : null,
              child: Text(_busy ? 'Mengirim...' : widget.button),
            ),
          ],
        ),
      ),
    );
  }
}
