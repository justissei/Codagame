import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/forum.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/app_sheet.dart';
import '../widgets/forum_parts.dart';
import '../widgets/pill_switch.dart';
import '../widgets/row_group.dart';
import '../widgets/swipe_tabs.dart';
import '../widgets/tap_row.dart';

/// Forum, in three parts: the public chat, the questions of every class and
/// the mini projects people show.
class ForumScreen extends StatefulWidget {
  const ForumScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.forum,
  });

  final Course course;
  final ProgressStore progress;
  final Forum forum;

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  PostKind _part = PostKind.chat;

  /// Whose questions show; null for every class.
  Chapter? _class;

  Forum get forum => widget.forum;
  DateTime get _now => widget.progress.now;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: forum,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
                  child: Row(
                    spacing: 4,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Kembali',
                        onPressed: () =>
                            context.canPop() ? context.pop() : context.go('/'),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Forum',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: PillSwitch(
                    options: const {
                      PostKind.chat: 'Chat',
                      PostKind.question: 'Tanya',
                      PostKind.project: 'Project',
                    },
                    chosen: _part,
                    onChanged: (part) => setState(() => _part = part),
                  ),
                ),
                const _SampleNote(),
                Expanded(
                  child: SwipeTabs(
                    index: _part.index,
                    onSwipe: (i) => setState(() => _part = PostKind.values[i]),
                    children: [
                      _chat(context),
                      _questions(context),
                      _projects(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _chat(BuildContext context) {
    final posts = forum.chat;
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

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            // Starts at the newest, at the bottom.
            reverse: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            itemCount: posts.length,
            itemBuilder: (context, fromEnd) {
              final i = posts.length - 1 - fromEnd;
              final post = posts[i];
              final before = i == 0 ? null : posts[i - 1];
              final after = i == posts.length - 1 ? null : posts[i + 1];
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
                        ? QuestionCard(post, now: _now)
                        : Bubble(
                            post,
                            first: first,
                            last: !together(post, after),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
        Composer(hint: 'Tulis pesan', onSend: forum.say),
      ],
    );
  }

  Widget _questions(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    final posts = forum.of(PostKind.question, _class);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            children: [
              TapCard(
                label: 'Kelas: ${_class?.title ?? 'Semua kelas'}. Ganti',
                onTap: () async {
                  final picked = await _pickClass(context, all: true);
                  if (picked != null && mounted) {
                    setState(() => _class = picked.chapter);
                  }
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
              const SizedBox(height: 12),
              if (posts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Belum ada pertanyaan di kelas ini. Kamu boleh jadi yang '
                    'pertama.',
                    style: text.bodyMedium,
                  ),
                ),
              for (final post in posts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: QuestionCard(post, now: _now),
                ),
            ],
          ),
        ),
        _BottomButton('Tulis pertanyaan', () => _write(context)),
      ],
    );
  }

  Widget _projects(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          children: [
            for (final post in forum.of(PostKind.project))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ProjectCard(post, now: _now),
              ),
          ],
        ),
      ),
      _BottomButton('Pamerkan project', () => _show(context)),
    ],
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
            for (final c in [if (all) null, ...widget.course.chapters])
              TapRow(
                label: c?.title ?? 'Semua kelas',
                onTap: () {
                  picked = (chapter: c);
                  Navigator.pop(context);
                },
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    c?.title ?? 'Semua kelas',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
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
      builder: (_) => _WriteSheet(
        title: 'Tanya soal ${chapter.title}',
        note: 'Pertanyaanmu juga muncul di Chat.',
        field: 'Pertanyaanmu',
        button: 'Kirim pertanyaan',
        onSend: (body) => forum.ask(body, chapter),
      ),
    );
  }

  Future<void> _show(BuildContext context) => showAppSheet(
    context,
    builder: (sheet) {
      final text = Theme.of(sheet).textTheme;
      final done = [
        for (final c in widget.course.chapters)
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
              TapRow(
                label: lesson.title,
                onTap: () {
                  Navigator.pop(sheet);
                  _describe(context, chapter, lesson);
                },
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(lesson.title, style: text.bodyMedium),
                ),
              ),
          ],
        ),
      );
    },
  );

  Future<void> _describe(BuildContext context, Chapter chapter, Lesson l) {
    final step = l.steps.whereType<CodeEditStep>().last;
    return showAppSheet(
      context,
      builder: (_) => _WriteSheet(
        title: l.title,
        note:
            'Semua orang di forum bisa melihat kodenya. Ganti dulu nama asli, '
            'alamat, dan nomor HP kalau ada di halamanmu.',
        field: 'Ceritakan project-mu',
        button: 'Pamerkan project',
        onSend: (body) => forum.show(
          body,
          chapter,
          step.programFor([widget.progress.draftOf(l.id) ?? step.solution]),
        ),
      ),
    );
  }
}

/// Says that these posts are not real.
/// shortcut: goes away together with [Forum.sample].
class _SampleNote extends StatelessWidget {
  const _SampleNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
    child: Text(
      'Contoh tampilan. Semua isinya karangan dan tulisanmu belum terkirim.',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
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
  const _ProjectCard(this.post, {required this.now});

  final ForumPost post;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    return RowGroup(
      children: [
        GroupRow(
          leading: AuthorPhoto(post.photo, size: 40),
          title: post.author,
          note: '${placeName(post)} · ${ago(post.at, now)}',
          label:
              'Project ${post.author}, ${placeName(post)}. ${post.body} '
              '${replyCount(post)}',
          onTap: () => context.push('/forum/post/${post.id}'),
        ),
        ExcludeSemantics(
          child: GroupBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(post.body, style: text.bodyMedium),
                Row(
                  spacing: 8,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 16,
                      color: p.inkMuted,
                    ),
                    Text(replyCount(post), style: text.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({
    required this.title,
    required this.note,
    required this.field,
    required this.button,
    required this.onSend,
  });

  final String title;
  final String note;
  final String field;
  final String button;
  final ValueChanged<String> onSend;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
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
            minLines: 3,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            style: text.bodyMedium,
            decoration: InputDecoration(
              labelText: widget.field,
              alignLabelWithHint: true,
            ),
          ),
          ListenableBuilder(
            listenable: _text,
            builder: (context, _) => FilledButton(
              onPressed: _text.text.trim().isEmpty
                  ? null
                  : () {
                      widget.onSend(_text.text.trim());
                      Navigator.pop(context);
                    },
              child: Text(widget.button),
            ),
          ),
        ],
      ),
    );
  }
}
