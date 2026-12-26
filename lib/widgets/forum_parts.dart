import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../logic/reminder.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'forum_actions.dart';
import 'sticker_tile.dart';
import 'tap_row.dart';

String forumClock(DateTime at) {
  final t = at.toLocal();
  return clock(t.hour * 60 + t.minute);
}

/// "Baru saja", "8 menit lalu", "2 jam lalu", "3 hari lalu".
String ago(DateTime at, DateTime now) {
  final d = now.difference(at);
  return d.inMinutes < 1
      ? 'Baru saja'
      : d.inHours < 1
      ? '${d.inMinutes} menit lalu'
      : d.inDays < 1
      ? '${d.inHours} jam lalu'
      : '${d.inDays} hari lalu';
}

String replyCount(ForumPost post) =>
    post.replies == 0 ? 'Belum dibalas' : '${post.replies} balasan';

/// What went wrong, in words. [often] says it for a limit that was reached.
String forumProblem(
  BackendError error, {
  String often = 'Terlalu sering. Tunggu sebentar, ya.',
}) => switch (error) {
  BackendError.offline => 'Nggak ada internet. Coba lagi nanti.',
  BackendError.slow =>
    'Internetnya lambat. Cek dulu apakah sudah masuk, lalu coba lagi.',
  BackendError.tooMany => often,
  BackendError.notAllowed => 'Kamu belum boleh melakukan ini.',
  BackendError.gone => 'Tulisan ini sudah nggak ada.',
  _ => 'Ada yang salah. Coba lagi sebentar lagi.',
};

class AuthorPhoto extends StatelessWidget {
  const AuthorPhoto(this.post, {super.key, this.size = 40});

  final ForumPost post;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ProfilePhoto(
      Sticker.values.asNameMap()[post.photo],
      frame: ShopItem.values.asNameMap()[post.frame],
      size: size,
    ),
  );
}

/// A question as it shows between chat messages and in its own list. A tap
/// opens its page, where the replies are.
class QuestionCard extends StatelessWidget {
  const QuestionCard(
    this.post, {
    super.key,
    required this.place,
    required this.now,
  });

  final ForumPost post;
  final String place;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return TapCard(
      label:
          'Pertanyaan, $place. ${post.body} '
          '${post.author}, ${ago(post.at, now)}, ${replyCount(post)}',
      outline: p.tileEmpty,
      onTap: () => context.push('/forum/post/${post.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Pertanyaan',
                          style: TextStyle(
                            color:
                                Theme.of(context).brightness == Brightness.light
                                ? p.action
                                : p.terracotta,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        TextSpan(text: ' · $place'),
                      ],
                    ),
                    style: text.bodySmall,
                  ),
                  Text(post.body, style: text.bodyMedium),
                  Text(
                    '${post.author} · ${ago(post.at, now)} · '
                    '${replyCount(post)}',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: p.inkMuted),
          ],
        ),
      ),
    );
  }
}

/// The field at the bottom to write in, with its send button.
class Composer extends StatefulWidget {
  const Composer({super.key, required this.hint, required this.onSend});

  final String hint;

  /// The text stays in the field when this throws a [BackendException].
  final Future<void> Function(String body) onSend;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool _busy = false;
  String? _error;

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      await widget.onSend(body);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      problem = forumProblem(
        e.error,
        often: 'Kamu mengirim cepat sekali. Tunggu semenit, ya.',
      );
    }
    if (!mounted) return;
    if (problem == null) _text.clear();
    setState(() {
      _busy = false;
      _error = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: color, width: width),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: Theme.of(context).textTheme.bodySmall!
                    .copyWith(color: p.error),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  readOnly: _busy,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: maxMessage,
                  textCapitalization: TextCapitalization.sentences,
                  style: Theme.of(context).textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: Theme.of(context).textTheme.bodyMedium!
                        .copyWith(color: p.inkMuted),
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    enabledBorder: border(p.inkMuted, 1),
                    focusedBorder: border(p.action, 2),
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: _text,
                builder: (context, _) => IconButton(
                  tooltip: _busy ? 'Mengirim' : 'Kirim',
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  color: p.action,
                  onPressed: _busy || _text.text.trim().isEmpty ? null : _send,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One message: the author's photo and name beside the first of a row by the
/// same person; what the reader wrote stands on the right. A tap shows what can
/// be done with it.
class Bubble extends StatelessWidget {
  const Bubble(
    this.post, {
    super.key,
    this.first = true,
    this.last = true,
    required this.when,
    required this.onTap,
    this.extra,
  });

  final ForumPost post;

  /// Whether another message of the same author stands above or below.
  final bool first;
  final bool last;

  /// When it was written, in words that fit the place.
  final String when;
  final VoidCallback onTap;

  /// Shown inside, under the text.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final mine = post.mine;
    const round = Radius.circular(16), tight = Radius.circular(4);
    final bubble = Pressable(
      child: Material(
        color: mine ? p.tileEmpty : p.surface,
        borderRadius: BorderRadius.only(
          topLeft: mine || first ? round : tight,
          bottomLeft: mine || last ? round : tight,
          topRight: !mine || first ? round : tight,
          bottomRight: !mine || last ? round : tight,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              container: true,
              button: true,
              label:
                  '${mine ? 'Kamu' : post.author}, $when: '
                  '${post.body}. Buka pilihan',
              onTap: onTap,
              excludeSemantics: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      if (first && !mine)
                        Text(
                          post.author,
                          style: text.bodySmall!.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      Text(post.body, style: text.bodyMedium),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Flexible(
                            child: Text(
                              when,
                              style: text.bodySmall!.copyWith(fontSize: 12),
                            ),
                          ),
                          Icon(Icons.more_horiz, size: 16, color: p.inkMuted),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (extra != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: extra,
              ),
          ],
        ),
      ),
    );
    return Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!mine)
          SizedBox(
            width: 48,
            child: first
                ? Semantics(
                    container: true,
                    button: true,
                    label: 'Profil ${post.author}',
                    child: InkResponse(
                      onTap: () => openMember(context, post.author),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: AuthorPhoto(post),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        Flexible(child: bubble),
        // Keeps a long message from filling the whole width.
        if (!mine) const SizedBox(width: 32),
      ],
    );
  }
}
