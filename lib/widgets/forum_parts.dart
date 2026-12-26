import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../logic/reminder.dart';
import '../logic/stickers.dart';
import '../theme/palette.dart';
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
    post.replies.isEmpty ? 'Belum dibalas' : '${post.replies.length} balasan';

/// Which class, and which lesson when it was asked there.
String placeName(ForumPost post) =>
    [post.chapter!.title, ?post.lesson?.title].join(' · ');

class AuthorPhoto extends StatelessWidget {
  const AuthorPhoto(this.photo, {super.key, this.size = 32});

  final Sticker? photo;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: photo == null
        ? CircleAvatar(
            radius: size / 2,
            backgroundColor: Theme.of(context).extension<Palette>()!.tileEmpty,
            child: Icon(
              Icons.person_outline,
              size: size * 0.6,
              color: Theme.of(context).extension<Palette>()!.inkMuted,
            ),
          )
        : ProfilePhoto(photo, size: size),
  );
}

/// A question as it shows between chat messages and in its own list. A tap
/// opens its page, where the replies are.
class QuestionCard extends StatelessWidget {
  const QuestionCard(this.post, {super.key, required this.now});

  final ForumPost post;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return TapCard(
      label:
          'Pertanyaan, ${placeName(post)}. ${post.body} '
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
                        TextSpan(text: ' · ${placeName(post)}'),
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
  final ValueChanged<String> onSend;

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

  void _send() {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    _text.clear();
    widget.onSend(body);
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              minLines: 1,
              maxLines: 5,
              maxLength: 500,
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
              tooltip: 'Kirim',
              icon: const Icon(Icons.send),
              color: p.action,
              onPressed: _text.text.trim().isEmpty ? null : _send,
            ),
          ),
        ],
      ),
    );
  }
}

/// One message: the author's photo and name beside the first of a row by the
/// same person; what the reader wrote stands on the right.
class Bubble extends StatelessWidget {
  const Bubble(
    this.post, {
    super.key,
    this.first = true,
    this.last = true,
    this.extra,
  });

  final ForumPost post;

  /// Whether another message of the same author stands above or below.
  final bool first;
  final bool last;

  /// Shown inside, under the text.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final mine = post.mine;
    const round = Radius.circular(16), tight = Radius.circular(4);
    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? p.tileEmpty : p.surface,
        borderRadius: BorderRadius.only(
          topLeft: mine || first ? round : tight,
          bottomLeft: mine || last ? round : tight,
          topRight: !mine || first ? round : tight,
          bottomRight: !mine || last ? round : tight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          if (first && !mine)
            Text(
              post.author,
              style: text.bodySmall!.copyWith(fontWeight: FontWeight.w500),
            ),
          Text(post.body, style: text.bodyMedium),
          Text(
            forumClock(post.at),
            style: text.bodySmall!.copyWith(fontSize: 12),
          ),
          ?extra,
        ],
      ),
    );
    return Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (!mine) first ? AuthorPhoto(post.photo) : const SizedBox(width: 32),
        Flexible(child: bubble),
        // Keeps a long message from filling the whole width.
        if (!mine) const SizedBox(width: 24) else const SizedBox(),
      ],
    );
  }
}
