import 'package:codagame/theme/app_theme.dart';
import 'package:codagame/theme/palette.dart';
import 'package:codagame/widgets/markdown_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const code = TextStyle(fontFamily: 'monospace');

void main() {
  test('parses bold and inline code', () {
    final spans = parseInline('a **b** `c`', code: code).cast<TextSpan>();
    expect(spans.map((s) => s.text), ['a ', 'b', ' ', 'c']);
    expect(spans[1].style!.fontWeight, FontWeight.w600);
    expect(spans[3].style!.fontFamily, 'monospace');
  });

  test('unclosed marker stays literal', () {
    final spans = parseInline('a **b', code: code).cast<TextSpan>();
    expect(spans.map((s) => s.text).join(), 'a **b');
  });

  testWidgets('splits paragraphs on blank lines', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Palette.light, Brightness.light),
        home: const Scaffold(body: MarkdownText('p1\n\np2')),
      ),
    );
    expect(
      find.byType(RichText).evaluate().where((e) {
        final t = (e.widget as RichText).text.toPlainText();
        return t == 'p1' || t == 'p2';
      }),
      hasLength(2),
    );
  });
}
