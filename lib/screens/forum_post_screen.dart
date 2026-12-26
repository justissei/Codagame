import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/forum_parts.dart';
import '../widgets/markdown_text.dart';
import '../widgets/row_group.dart';
import '../widgets/sandbox_preview.dart';
import 'not_found_screen.dart';

/// One question or project with its replies, and the field to add one.
class ForumPostScreen extends StatefulWidget {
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
  State<ForumPostScreen> createState() => _ForumPostScreenState();
}

class _ForumPostScreenState extends State<ForumPostScreen> {
  SandboxSession? _sandbox;
  bool _code = false;

  @override
  void initState() {
    super.initState();
    if (widget.forum.byId(widget.id)?.program case final program?) {
      _sandbox = SandboxSession(hidden: !program.hasPage)
        ..run(SandboxJob(program));
    }
  }

  @override
  void dispose() {
    _sandbox?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.forum,
    builder: (context, _) {
      final post = widget.forum.byId(widget.id);
      return post == null ? const NotFoundScreen() : _page(context, post);
    },
  );

  Widget _page(BuildContext context, ForumPost post) {
    final text = Theme.of(context).textTheme;
    final question = post.kind == PostKind.question;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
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
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go('/forum'),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            question ? 'Pertanyaan' : 'Project',
                            style: text.headlineSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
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
                              style: text.labelLarge!.copyWith(
                                color: Theme.of(context)
                                    .extension<Palette>()!
                                    .inkMuted,
                              ),
                            ),
                          ),
                        ),
                        for (final reply in post.replies)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Bubble(
                              reply,
                              extra: _helpful(context, post, reply),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Composer(
                  hint: question ? 'Tulis jawaban' : 'Tulis komentar',
                  onSend: (body) => widget.forum.reply(post, body),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _opening(BuildContext context, ForumPost post) {
    final text = Theme.of(context).textTheme;
    return RowGroup(
      children: [
        GroupRow(
          leading: AuthorPhoto(post.photo, size: 40),
          title: post.author,
          note: '${placeName(post)} · ${ago(post.at, widget.progress.now)}',
        ),
        GroupBox(child: Text(post.body, style: text.bodyMedium)),
        if (_sandbox case final sandbox?)
          GroupBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                ProgramOutput(sandbox, post.program!, height: 280),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _code = !_code),
                    child: Text(_code ? 'Tutup kodenya' : 'Lihat kodenya'),
                  ),
                ),
                if (_code) CodeBlock(post.program!.code),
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
        onPressed: () => widget.forum.mark(post, reply),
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
