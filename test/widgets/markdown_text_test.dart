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

  Future<void> pumpCode(WidgetTester tester, String text) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Palette.light, Brightness.light),
        home: Scaffold(body: CodeBlock(text)),
      ),
    );
    await tester.pump();
  }

  const fade = ValueKey('code-more-fade');

  testWidgets('wide code shows a scrollbar and a fade at the right', (
    tester,
  ) async {
    await pumpCode(
      tester,
      '<p>Siapkan nasi, telur, dan kecap manis secukupnya.</p>',
    );
    expect(find.byKey(fade), findsOneWidget);
    final bar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(bar.thumbVisibility, isTrue);
    // Muted ink keeps the thumb visible on the light code field.
    expect(bar.thumbColor, Palette.light.inkMuted);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-2000, 0),
    );
    await tester.pump();
    expect(find.byKey(fade), findsNothing, reason: 'no fade at the end');
  });

  testWidgets('short code shows no fade', (tester) async {
    await pumpCode(tester, '<p>Hai</p>');
    expect(find.byKey(fade), findsNothing);
  });
}
