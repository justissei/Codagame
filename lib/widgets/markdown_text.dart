import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'side_scroll.dart';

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

/// The one style for code: samples and the editor share it.
TextStyle codeStyle(Palette p) =>
    TextStyle(fontFamily: codeFont, color: p.ink, fontSize: 14);

/// Lesson prose: paragraphs split on blank lines, bold and inline code.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.markdown, {super.key});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final code = codeStyle(p).copyWith(backgroundColor: p.tileEmpty);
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
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: p.tileEmpty,
        child: SideScroll(
          color: p.tileEmpty,
          child: Text(code, style: codeStyle(p).copyWith(height: 1.5)),
        ),
      ),
    );
  }
}
