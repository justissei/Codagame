import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

final _inline = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');

/// Spans for `**bold**` and `` `code` ``; anything else stays literal.
List<InlineSpan> parseInline(String text, {required TextStyle code}) {
  final spans = <InlineSpan>[];
  var at = 0;
  for (final m in _inline.allMatches(text)) {
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
    spans.add(
      m[1] != null
          ? TextSpan(
              text: m[1],
              style: const TextStyle(fontWeight: FontWeight.w600),
            )
          : TextSpan(text: m[2], style: code),
    );
    at = m.end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return spans;
}

TextStyle _codeStyle(Palette p) =>
    TextStyle(fontFamily: 'monospace', color: p.ink, fontSize: 14);

/// Lesson prose: paragraphs split on blank lines, bold and inline code.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.markdown, {super.key});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final code = _codeStyle(p).copyWith(backgroundColor: p.tileEmpty);
    final paragraphs = markdown.split(RegExp(r'\n\s*\n'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, para) in paragraphs.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Text.rich(
            TextSpan(children: parseInline(para.trim(), code: code)),
            style: Theme.of(context).textTheme.bodyMedium!
                .copyWith(height: 1.5),
          ),
        ],
      ],
    );
  }
}

/// A code sample: flat field, monospace, scrolls sideways for long lines.
class CodeBlock extends StatefulWidget {
  const CodeBlock(this.code, {super.key});

  final String code;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  final _scroll = ScrollController();

  /// True while code is hidden past the right edge.
  bool _more = false;

  bool _track(ScrollMetrics m) {
    final more = m.extentAfter > 0.5;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.tileEmpty,
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: (n) => _track(n.metrics),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) => _track(n.metrics),
                // Visible bar and fade tell beginners the code scrolls sideways.
                child: RawScrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  thumbColor: p.inkMuted,
                  thickness: 4,
                  radius: const Radius.circular(2),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                    child: Text(
                      widget.code,
                      style: _codeStyle(p).copyWith(height: 1.5),
                    ),
                  ),
                ),
              ),
            ),
            if (_more)
              Positioned(
                key: const ValueKey('code-more-fade'),
                top: 0,
                right: 0,
                bottom: 0,
                width: 40,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [p.tileEmpty.withValues(alpha: 0), p.tileEmpty],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
