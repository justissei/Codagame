import 'package:kodelima/logic/content.dart';
import 'package:kodelima/widgets/code_editor.dart';
import 'package:kodelima/widgets/symbol_row.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

const _step = CodeEditStep(
  id: 'e1',
  prompt: 'Tambahkan judul?',
  hints: ['Judul memakai h1.'],
  language: 'html',
  starter: '<p>Halo</p>',
  solution: '<h1>Aku</h1>\n<p>Halo</p>',
  checks: [
    Check(
      kind: 'selectorExists',
      label: 'Ada paragraf',
      message: 'Belum ada paragraf',
      args: {'selector': 'p'},
    ),
    Check(
      kind: 'selectorExists',
      label: 'Ada judul h1',
      message: 'Belum ada judul h1',
      args: {'selector': 'h1'},
    ),
  ],
);

const _course = [
  Chapter(
    id: 'a',
    title: 'Bab A',
    icon: Icons.code,
    description: 'Desc',
    miniProject: 'Proyek',
    lessons: [
      Lesson(
        id: 'a/01',
        title: 'Satu',
        icon: Icons.code,
        minutes: 3,
        xp: 10,
        steps: [_step],
      ),
    ],
  ),
];

final _editor = find.byType(EditableText);
final _preview = find.byKey(const ValueKey('fake-sandbox'));

void main() {
  Future<List<FakeSandbox>> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    double keyboard = 0,
  }) async {
    final made = FakeSandbox.install();
    await pumpApp(
      tester,
      '/lesson/a/01',
      course: courseOf(_course),
      size: size,
      textScale: textScale,
      keyboard: keyboard,
    );
    return made;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> check(
    WidgetTester tester,
    FakeSandbox sandbox,
    List<bool> passed,
  ) async {
    await tap(tester, 'Cek jawaban');
    sandbox
      ..ready()
      ..report(passed);
    await tester.pumpAndSettle();
  }

  VoidCallback? onButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed;

  testWidgets('starts on the starter code; blank code cannot be checked', (
    tester,
  ) async {
    final made = await open(tester);
    expect(made.single.hidden, isFalse);
    expect(made.single.documents, isEmpty);
    expect(find.text('<p>Halo</p>'), findsOneWidget);
    expect(_preview, findsNothing);
    expect(onButton(tester), isNotNull);

    await tester.enterText(_editor, ' \n ');
    await tester.pump();
    expect(onButton(tester), isNull);
  });

  testWidgets('Hasil closes the keyboard and runs the code once', (
    tester,
  ) async {
    final made = await open(tester);
    await tester.enterText(_editor, '<h1>Hai</h1>');
    await tester.pump(const Duration(seconds: 1));
    expect(made.single.documents, isEmpty, reason: 'typing on Kode');

    await tap(tester, 'Hasil');
    expect(_preview, findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(made.single.documents, hasLength(1));
    expect(made.single.job['code'], '<h1>Hai</h1>');
    expect(made.single.job['checks'], isEmpty);
    expect(made.single.job['limitMs'], 200);
    expect(tester.getSize(_preview).height, 240);
  });

  testWidgets('Cek opens Hasil and lists every check', (tester) async {
    final made = await open(tester);
    await tap(tester, 'Cek jawaban');
    expect(_preview, findsOneWidget);
    expect(find.text('Mengecek...'), findsOneWidget);
    expect(made.single.documents, hasLength(1), reason: 'no preview run');
    expect(made.single.job['checks'], hasLength(2));

    made.single
      ..ready()
      ..report([true, false]);
    await tester.pumpAndSettle();
    expect(find.text('Ada paragraf'), findsOneWidget);
    expect(find.text('Belum ada judul h1'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNWidgets(2), reason: 'and Tutup');
    expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);
    expect(find.text('Minta petunjuk'), findsOneWidget);
  });

  testWidgets('the tabs wait until a check is done', (tester) async {
    final made = await open(tester);
    await tap(tester, 'Cek jawaban');
    // On the web, hiding the page would end its run.
    await tester.tap(find.text('Kode'), warnIfMissed: false);
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.text('Kode'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_preview, findsOneWidget);
    expect(made.single.documents, hasLength(1));
    made.single
      ..ready()
      ..report([true, true]);
    await tester.pumpAndSettle();
    expect(find.text('Benar!'), findsOneWidget);
  });

  testWidgets('the list stays until the code changes', (tester) async {
    final made = await open(tester);
    await check(tester, made.single, [true, false]);
    await tap(tester, 'Kode');
    await tap(tester, 'Hasil');
    expect(find.text('Belum ada judul h1'), findsOneWidget);
    expect(made.single.documents, hasLength(1));

    await tap(tester, 'Kode');
    await tester.enterText(_editor, '<h1>Hai</h1>');
    await tap(tester, 'Hasil');
    expect(find.text('Belum ada judul h1'), findsNothing);
    expect(find.text('Belum tepat, coba lagi.'), findsNothing);
    expect(made.single.documents, hasLength(2));
  });

  testWidgets('moving the cursor keeps the result', (tester) async {
    final made = await open(tester);
    await check(tester, made.single, [true, false]);
    await tap(tester, 'Kode');
    tester.widget<EditableText>(_editor).controller.selection =
        const TextSelection.collapsed(offset: 2);
    await tester.pump();
    expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);
  });

  testWidgets('the console shows only when it has something', (tester) async {
    final handle = tester.ensureSemantics();
    final made = await open(tester);
    await tap(tester, 'Hasil');
    made.single.ready();
    await tester.pumpAndSettle();
    expect(find.text('Konsol'), findsNothing);

    made.single
      ..log('halo')
      ..log('x is not defined', isError: true);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Konsol')),
      isSemantics(isHeader: true),
    );
    expect(find.text('halo'), findsOneWidget);
    expect(find.text('x is not defined'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    handle.dispose();
  });

  testWidgets('starting over asks first', (tester) async {
    await open(tester);
    TextButton reset() =>
        tester.widget(find.widgetWithText(TextButton, 'Ulang dari awal'));
    expect(reset().onPressed, isNull);

    await tester.enterText(_editor, 'baru');
    await tester.pump();
    await tap(tester, 'Ulang dari awal');
    expect(find.text('Kembalikan kode awal?'), findsOneWidget);
    await tap(tester, 'Batal');
    expect(find.text('baru'), findsOneWidget);

    await tap(tester, 'Ulang dari awal');
    await tap(tester, 'Ulang dari awal');
    expect(find.text('<p>Halo</p>'), findsOneWidget);
    expect(reset().onPressed, isNull);
  });

  testWidgets('a wide screen shows both sides and runs after a pause', (
    tester,
  ) async {
    final made = await open(tester, size: const Size(700, 900));
    expect(find.byType(TabBar), findsNothing);
    expect(_editor, findsOneWidget);
    expect(_preview, findsOneWidget);
    expect(made.single.documents, hasLength(1), reason: 'the starter');

    await tester.enterText(_editor, 'a');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(_editor, 'ab');
    await tester.pump(const Duration(milliseconds: 499));
    expect(made.single.documents, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(made.single.documents, hasLength(2));
    expect(made.single.job['code'], 'ab');
  });

  testWidgets('Cek right after typing is not replaced by a preview', (
    tester,
  ) async {
    final made = await open(tester, size: const Size(700, 900));
    await tester.enterText(_editor, 'ab');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Cek jawaban'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(made.single.job['checks'], hasLength(2));
    made.single
      ..ready()
      ..report([true, true]);
    await tester.pumpAndSettle();
    expect(find.text('Benar!'), findsOneWidget);
  });

  testWidgets('a check that was replaced can be started again', (tester) async {
    final made = await open(tester, size: const Size(700, 900));
    await tester.enterText(_editor, 'ab');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Cek jawaban'));
    // The preview's pause ends before the next frame could cancel it.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(made.single.job['checks'], isEmpty);
    expect(onButton(tester), isNotNull);
  });

  testWidgets('a right answer locks the code', (tester) async {
    final made = await open(tester);
    await check(tester, made.single, [true, true]);
    expect(find.text('Lanjut'), findsOneWidget);
    await tap(tester, 'Kode');
    expect(tester.widget<CodeEditor>(find.byType(CodeEditor)).readOnly, isTrue);
  });

  group('symbol row', () {
    testWidgets('takes the place of the button above the keyboard', (
      tester,
    ) async {
      await open(tester, keyboard: 300);
      expect(find.byType(SymbolRow), findsNothing);
      await tester.showKeyboard(_editor);
      await tester.pump();
      expect(find.byType(SymbolRow), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('leaves with the keyboard, even if the editor has focus', (
      tester,
    ) async {
      await open(tester);
      await tester.showKeyboard(_editor);
      await tester.pump();
      expect(find.byType(SymbolRow), findsNothing);
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets(
      'never shows on a computer',
      variant: TargetPlatformVariant.desktop(),
      (tester) async {
        await open(tester, keyboard: 300);
        await tester.showKeyboard(_editor);
        await tester.pump();
        expect(find.byType(SymbolRow), findsNothing);
      },
    );
  });

  testWidgets('no overflow at 320 px and text scale 2', (tester) async {
    final made = await open(tester, size: const Size(320, 640), textScale: 2);
    await tester.enterText(_editor, '${'x' * 80}\n' * 12);
    await tester.pump();
    await tap(tester, 'Ulang dari awal');
    expect(tester.takeException(), isNull);
    await tap(tester, 'Batal');
    await tap(tester, 'Cek jawaban');
    made.single
      ..ready()
      ..log('kata' * 40)
      ..log('salah', isError: true)
      ..report([true, false]);
    await tester.pumpAndSettle();
    expect(find.text('Konsol'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
