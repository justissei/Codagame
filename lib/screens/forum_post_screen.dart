import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../store/progress_store.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import '../theme/palette.dart';
import '../widgets/forum_actions.dart';
import '../widgets/forum_gate.dart';
import '../widgets/forum_parts.dart';
import '../widgets/forum_photo.dart';
import '../widgets/markdown_text.dart';
import '../widgets/row_group.dart';
import '../widgets/sandbox_preview.dart';
import 'home_logic.dart';
import 'not_found_screen.dart';

/// One question or project with its replies, and the field to add one.
class ForumPostScreen extends StatelessWidget {
  const ForumPostScreen({
    super.key,
    required this.id,
    required this.forum,
    required this.progress,
  });

  final int? id;
  final Forum forum;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) => switch (id) {
    null => const NotFoundScreen(),
    final id => ForumGate(
      forum: forum,
      builder: (_) => _Post(id: id, forum: forum, progress: progress),
    ),
  };
}

class _Post extends StatefulWidget {
  const _Post({required this.id, required this.forum, required this.progress});

  final int id;
  final Forum forum;
  final ProgressStore progress;

  @override
  State<_Post> createState() => _PostState();
}

class _PostState extends State<_Post> {
  ForumPost? _post;
  List<ForumPost> _replies = const [];
  bool _gone = false;
  BackendError? _error;
  bool _loading = false, _again = false;

  /// What went wrong with marking a reply.
  String? _problem;

  late final StreamSubscription<bool> _changes;
  final _scroll = ScrollController();
  SandboxSession? _sandbox;
  bool _code = false;

  Forum get forum => widget.forum;

  @override
  void initState() {
    super.initState();
    _changes = forum.changes.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _changes.cancel();
    _scroll.dispose();
    _sandbox?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) {
      _again = true;
      return;
    }
    _loading = true;
    do {
      _again = false;
      try {
        final (post, replies) = await (
          forum.post(widget.id),
          forum.replies(widget.id),
        ).wait;
        if (!mounted) return;
        setState(() {
          _gone = post == null;
          _post = post ?? _post;
          _replies = replies;
          _error = null;
          if (_sandbox == null && post != null) _run(post);
        });
      } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (e) {
        final cause = (e.errors.$1 ?? e.errors.$2)!.error;
        debugPrint('Forum: $cause');
        if (!mounted) return;
        setState(
          () => _error = cause is BackendException
              ? cause.error
              : BackendError.other,
        );
      }
    } while (_again);
    _loading = false;
  }

  void _run(ForumPost post) {
    final program = forum.programOf(post);
    if (program == null) return;
    _sandbox = SandboxSession(hidden: !program.hasPage)
      ..run(SandboxJob(program));
  }

  Future<void> _mark(ForumPost reply) async {
    String? problem;
    try {
      await forum.mark(_post!, reply);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      problem = forumProblem(e.error);
    }
    if (mounted) setState(() => _problem = problem);
  }

  Future<void> _more(ForumPost post) async {
    final gone = await showPostActions(context, forum, post);
    // The whole page goes with its own post, or with the one who wrote it.
    if (gone && mounted && post.kind != null) {
      context.canPop() ? context.pop() : context.go('/forum');
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    final question = post?.kind == PostKind.question;
    return ForumPage(
      title: post == null
          ? 'Forum'
          : question
          ? 'Pertanyaan'
          : 'Project',
      back: '/forum',
      action: post == null || _gone
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              tooltip: 'Pilihan',
              onPressed: () => _more(post),
            ),
      child: _gone
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Tulisan ini sudah nggak ada. Mungkin dihapus penulisnya atau '
                'sedang dicek.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : post != null
          ? _page(context, post)
          : _error != null
          ? ForumTrouble(_error!, onRetry: _load)
          : const ForumLoading(),
    );
  }

  Widget _page(BuildContext context, ForumPost post) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _opening(context, post),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Semantics(
                    header: true,
                    child: Text(
                      replyCount(post),
                      style: text.labelLarge!.copyWith(color: p.inkMuted),
                    ),
                  ),
                ),
                if (_problem case final problem?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        problem,
                        style: text.bodyMedium!.copyWith(color: p.error),
                      ),
                    ),
                  ),
                for (final reply in _replies)
                  Padding(
                    key: ValueKey(reply.id),
                    padding: const EdgeInsets.only(top: 12),
                    child: Bubble(
                      reply,
                      when: ago(reply.at, widget.progress.now),
                      onTap: () => _more(reply),
                      extra: _helpful(context, post, reply),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (forum.me!.canWrite)
          Composer(
            hint: post.kind == PostKind.question
                ? 'Tulis jawaban'
                : 'Tulis komentar',
            onSend: (body) async {
              await forum.reply(post, body);
              await _load();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_scroll.hasClients) {
                  _scroll.jumpTo(_scroll.position.maxScrollExtent);
                }
              });
            },
          ),
      ],
    );
  }

  Widget _opening(BuildContext context, ForumPost post) {
    final text = Theme.of(context).textTheme;
    return RowGroup(
      children: [
        GroupRow(
          leading: AuthorPhoto(post),
          title: post.author,
          note:
              '${forum.classOf(post)?.title ?? 'Kelas lain'} · '
              '${ago(post.at, widget.progress.now)}',
          onTap: () => openMember(context, post.author),
        ),
        GroupBox(child: Text(post.body, style: text.bodyMedium)),
        if (post.picture case final name?)
          GroupBox(
            child: ForumPhoto(key: ValueKey(name), forum: forum, name: name),
          ),
        if (forum.lessonOf(post) case final lesson?)
          GroupRow(
            leading: Icon(lesson.icon),
            title: lesson.title,
            note: post.step == null
                ? 'Buka pelajarannya'
                : 'Buka pelajarannya, langkah ${post.step}',
            onTap: () => context.push(
              // From its class where the roadmap has not come to it yet.
              lessonUrl(
                lesson.id,
                byClass:
                    lessonLock(
                      forum.course,
                      widget.progress,
                      lesson,
                      byClass: false,
                    ) !=
                    null,
              ),
            ),
          ),
        if (post.code case final code?)
          GroupBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                if (_sandbox case final sandbox?)
                  ProgramOutput(sandbox, forum.programOf(post)!, height: 280),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _code = !_code),
                    child: Text(_code ? 'Tutup kodenya' : 'Lihat kodenya'),
                  ),
                ),
                if (_code) CodeBlock(code),
              ],
            ),
          ),
      ],
    );
  }

  /// The mark on the helpful reply, which only the asker can set.
  Widget? _helpful(BuildContext context, ForumPost post, ForumPost reply) {
    if (post.kind != PostKind.question) return null;
    final p = Theme.of(context).extension<Palette>()!;
    final marked = post.helpful == reply.id;
    if (post.mine && !reply.mine) {
      return TextButton(
        onPressed: () => _mark(reply),
        child: Text(marked ? 'Batalkan tanda membantu' : 'Ini membantu'),
      );
    }
    return marked
        ? Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(Icons.check, size: 16, color: p.success),
              Flexible(
                child: Text(
                  'Membantu penanya',
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(color: p.success, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          )
        : null;
  }
}
