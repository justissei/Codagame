import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/code_editor.dart';
import 'package:kodelima/widgets/side_scroll.dart';
import 'package:kodelima/widgets/symbol_row.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late TextEditingController controller;
  late FocusNode focus;

  setUp(() {
    controller = TextEditingController();
    focus = FocusNode();
  });
  tearDown(() {
    controller.dispose();
    focus.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1,
    bool readOnly = false,
    String language = 'html',
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Palette.light, Brightness.light),
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                CodeEditor(
                  controller: controller,
                  focusNode: focus,
                  readOnly: readOnly,
                ),
                SymbolRow(controller: controller, language: language),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  RenderEditable editable(WidgetTester tester) =>
      tester.state<EditableTextState>(find.byType(EditableText)).renderEditable;

  /// Caret position on screen for [offset] in the text.
  Rect caret(WidgetTester tester, int offset) {
    final box = editable(tester);
    final local = box.getLocalRectForCaret(TextPosition(offset: offset));
    return local.shift(box.localToGlobal(Offset.zero));
  }

  group('insertAtCursor', () {
    test('symbol replaces the selection and ends composing', () {
      controller.value = const TextEditingValue(
        text: 'abcd',
        selection: TextSelection(baseOffset: 1, extentOffset: 3),
        composing: TextRange(start: 0, end: 4),
      );
      insertAtCursor(controller, '<');
      expect(controller.text, 'a<d');
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
      expect(controller.value.composing, TextRange.empty);
    });

    test('a backwards selection is replaced too', () {
      controller.value = const TextEditingValue(
        text: 'abcd',
        selection: TextSelection(baseOffset: 3, extentOffset: 1),
      );
      insertAtCursor(controller, '<');
      expect(controller.text, 'a<d');
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
    });

    test('goes to the end without a valid selection', () {
      controller.value = const TextEditingValue(text: 'ab');
      insertAtCursor(controller, '>');
      expect(controller.text, 'ab>');
      expect(controller.selection, const TextSelection.collapsed(offset: 3));
    });
  });

  testWidgets('symbols are named, big enough and keep the focus', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    const names = {
      'kurang dari': '<',
      'lebih dari': '>',
      'garis miring': '/',
      'kurung kurawal buka': '{',
      'kurung kurawal tutup': '}',
      'kurung buka': '(',
      'kurung tutup': ')',
      'titik koma': ';',
      'sama dengan': '=',
      'kutip dua': '"',
      'kutip satu': "'",
      'titik dua': ':',
    };
    for (final name in names.keys) {
      final key = find.bySemanticsLabel(name);
      await tester.ensureVisible(key);
      await tester.pump();
      expect(tester.getSize(key), const Size(48, 48), reason: name);
      await tester.tap(key);
      await tester.pump();
      expect(focus.hasFocus, isTrue, reason: name);
    }
    expect(controller.text, names.values.join());
  });

  testWidgets('a symbol closes the menu over the selected word', (
    tester,
  ) async {
    controller.text = 'halo';
    await pump(tester);
    await tester.longPressAt(caret(tester, 2).center);
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('kurang dari'));
    await tester.pumpAndSettle();
    expect(controller.text, '<');
    expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
  });

  for (final (language, first) in [
    ('html', '< > / = " \' :'),
    ('css', '{ } : ; ( ) "'),
    ('js', '( ) { } ; = "'),
  ]) {
    testWidgets('a 360 phone starts with the symbols $language needs most', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, language: language);
      final keys = find.descendant(
        of: find.byType(SymbolRow),
        matching: find.byType(Text),
      );
      final shown = [
        for (final key in keys.evaluate())
          if (tester.getRect(find.byWidget(key.widget)).right < 360)
            (key.widget as Text).data,
      ];
      expect(shown.join(' '), first);
      expect(keys, findsNWidgets(12));
    });
  }

  testWidgets('the row shows that more symbols are hidden', (tester) async {
    tester.view.physicalSize = const Size(384, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester);
    await tester.pump();
    final fade = find.descendant(
      of: find.byType(SymbolRow),
      matching: find.byKey(const ValueKey('code-more-fade')),
    );
    expect(fade, findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('titik dua'));
    await tester.pumpAndSettle();
    expect(fade, findsNothing);
  });

  testWidgets('the scroll bar does not take taps from the symbols', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester);
    await tester.pumpAndSettle();
    final row = tester.getRect(find.byType(SymbolRow));
    final before = tester.getTopLeft(find.bySemanticsLabel('kurang dari'));
    // On the bar, right of its thumb.
    await tester.tapAt(Offset(row.right - 60, row.bottom - 2));
    await tester.pumpAndSettle();
    expect(controller.text, hasLength(1));
    expect(tester.getTopLeft(find.bySemanticsLabel('kurang dari')), before);
  });

  /// Where readable code ends: at the fade, or at the edge without one.
  double codeEnd(WidgetTester tester) {
    final editor = find.byType(CodeEditor);
    final fade = find.descendant(
      of: editor,
      matching: find.byKey(const ValueKey('code-more-fade')),
    );
    return fade.evaluate().isEmpty
        ? tester.getRect(editor).right
        : tester.getRect(fade).left;
  }

  for (final (place, at) in [('middle', 100), ('end', 200)]) {
    testWidgets('a symbol in the $place of a long line is not faded', (
      tester,
    ) async {
      controller.text = 'x' * 200;
      await pump(tester);
      focus.requestFocus();
      controller.selection = TextSelection.collapsed(offset: at);
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.bySemanticsLabel('kurang dari'));
        await tester.pumpAndSettle();
      }
      expect(controller.text.substring(at, at + 10), '<' * 10);
      final cursor = caret(tester, at + 10);
      expect(cursor.left, greaterThan(0));
      expect(cursor.right, lessThanOrEqualTo(codeEnd(tester)));
    });
  }

  testWidgets('Enter after a long last line shows the new line', (
    tester,
  ) async {
    controller.text = '${'x\n' * 40}${'x' * 200}';
    final end = controller.text.length;
    await pump(tester);
    await tester.showKeyboard(find.byType(EditableText));
    controller.selection = TextSelection.collapsed(offset: end);
    tester
        .state<EditableTextState>(find.byType(EditableText))
        .bringIntoView(TextPosition(offset: end));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.unspecified);
    await tester.pumpAndSettle();
    final cursor = caret(tester, end + 1);
    expect(cursor.left, greaterThan(0));
    expect(cursor.bottom, lessThan(600));
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('line numbers match their lines at text scale $scale', (
      tester,
    ) async {
      controller.text = 'a\nb\nc';
      await pump(tester, textScale: scale);
      final numbers = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('1\n2\n3'),
          matching: find.byType(RichText),
        ),
      );
      final top = numbers.localToGlobal(Offset.zero).dy;
      for (final line in [0, 1, 2]) {
        final at = TextPosition(offset: line * 2);
        final box = editable(tester);
        final number = numbers.getOffsetForCaret(at, Rect.zero).dy + top;
        final code = box.getEndpointsForSelection(
          TextSelection.fromPosition(at),
        );
        final codeBottom = box.localToGlobal(code.single.point).dy;
        final numberBottom = number + numbers.getFullHeightForCaret(at);
        expect(numberBottom, moreOrLessEquals(codeBottom, epsilon: 1));
      }
    });
  }

  testWidgets('scrolled code stays clear of the line numbers', (tester) async {
    controller.text = 'x' * 200;
    await pump(tester);
    final number = tester.getRect(
      find.descendant(of: find.byType(CodeEditor), matching: find.text('1')),
    );
    final code = tester.getRect(
      find.descendant(
        of: find.byType(CodeEditor),
        matching: find.byType(SideScroll),
      ),
    );
    expect(code.left - number.right, greaterThanOrEqualTo(8));
  });

  testWidgets('new lines get a number', (tester) async {
    await pump(tester);
    expect(find.text('1'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'a\n');
    await tester.pump();
    expect(find.text('1\n2'), findsOneWidget);
  });

  testWidgets('a long line does not wrap', (tester) async {
    controller.text = 'x' * 200;
    await pump(tester);
    expect(caret(tester, 199).top, caret(tester, 0).top);
    expect(find.byKey(const ValueKey('code-more-fade')), findsNothing);
    await tester.pump();
    expect(find.byKey(const ValueKey('code-more-fade')), findsOneWidget);
  });

  testWidgets('is at least 8 lines tall and tappable across its width', (
    tester,
  ) async {
    await pump(tester);
    final box = tester.getRect(find.byType(EditableText));
    expect(box.height, greaterThanOrEqualTo(8 * 21));
    expect(box.width, greaterThan(700));
    await tester.tapAt(box.bottomRight - const Offset(8, 8));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('the keyboard does not change the code', (tester) async {
    await pump(tester);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.autocorrect, isFalse);
    // Off would mark it as a password field on Android.
    expect(field.enableSuggestions, isTrue);
    expect(field.smartDashesType, SmartDashesType.disabled);
    expect(field.smartQuotesType, SmartQuotesType.disabled);
    expect(field.textCapitalization, TextCapitalization.none);
    expect(field.keyboardType, TextInputType.url);
  });

  testWidgets('other platforms keep the plain code field', (tester) async {
    await pump(tester);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.keyboardType, TextInputType.multiline);
    expect(field.enableSuggestions, isFalse);
    expect(field.onEditingComplete, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('Enter starts a new line and keeps the keyboard', (tester) async {
    controller.text = 'ab';
    await pump(tester);
    await tester.showKeyboard(find.byType(EditableText));
    controller.selection = const TextSelection.collapsed(offset: 1);
    await tester.testTextInput.receiveAction(TextInputAction.unspecified);
    await tester.pump();
    expect(controller.text, 'a\nb');
    expect(controller.selection, const TextSelection.collapsed(offset: 2));
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('two spaces stay two spaces', (tester) async {
    await pump(tester);
    Future<void> type(String text, int cursor) async {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor),
        ),
      );
      await tester.pump();
    }

    await tester.showKeyboard(find.byType(EditableText));
    await type('a b', 2);
    await type('a. b', 3);
    expect(controller.text, 'a  b');
    expect(controller.selection, const TextSelection.collapsed(offset: 3));

    // A full stop typed by hand stays.
    await type('a', 1);
    await type('a.', 2);
    await type('a. ', 3);
    expect(controller.text, 'a. ');
  });

  testWidgets('is read as an editor, without the line numbers', (tester) async {
    final handle = tester.ensureSemantics();
    controller.text = 'abc';
    await pump(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Editor kode')),
      isSemantics(isTextField: true, value: 'abc'),
    );
    expect(find.bySemanticsLabel('1'), findsNothing);
    handle.dispose();
  });

  testWidgets('read only keeps the code as it is', (tester) async {
    await pump(tester, readOnly: true);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      isTrue,
    );
  });

  testWidgets('a tap on the numbers or the edge opens the keyboard', (
    tester,
  ) async {
    controller.text = '<h1></h1>';
    await pump(tester);
    final box = tester.getRect(find.byType(CodeEditor));
    for (final spot in [
      box.topLeft + const Offset(16, 20),
      box.bottomRight - const Offset(4, 30),
    ]) {
      // Back closes the keyboard but leaves the focus.
      tester.testTextInput.hide();
      await tester.tapAt(spot);
      await tester.pump();
      expect(focus.hasFocus, isTrue, reason: '$spot');
      expect(tester.testTextInput.isVisible, isTrue, reason: '$spot');
    }
  });

  testWidgets('a tap on the numbers keeps the focus', (tester) async {
    await pump(tester);
    focus.requestFocus();
    await tester.pump();
    var changes = 0;
    focus.addListener(() => changes++);
    final box = tester.getRect(find.byType(CodeEditor));
    // Flutter treats a mouse like a touch on the web: outside means unfocus.
    await tester.tapAt(
      box.topLeft + const Offset(16, 20),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(changes, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a tap on the edge does nothing while read only', (tester) async {
    await pump(tester, readOnly: true);
    final box = tester.getRect(find.byType(CodeEditor));
    await tester.tapAt(box.topLeft + const Offset(16, 20));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });
}
