import 'package:kodelima/logic/content.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

const _check = Check(
  kind: 'tagsClosed',
  label: 'Tag cocok',
  message: 'Tag belum cocok',
);

const _fill = FillBlankStep(
  id: 'f1',
  prompt: 'Lengkapi?',
  hints: ['Pembuka dan penutup sama.'],
  template: '<___>Halo</p>',
  tokens: ['h1', 'p'],
  checks: [_check],
  solution: ['p'],
);

Course _course(List<LessonStep> steps) => courseOf([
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
        steps: steps,
      ),
    ],
  ),
]);

FilledButton button(WidgetTester t) =>
    t.widget<FilledButton>(find.byType(FilledButton));

void main() {
  /// Opens a fill_blank that runs code, fills it and taps Cek.
  Future<List<FakeSandbox>> check(
    WidgetTester tester, {
    List<LessonStep> steps = const [_fill],
  }) async {
    final made = FakeSandbox.install();
    await pumpApp(tester, '/lesson/a/01', course: _course(steps));
    await tester.tap(find.bySemanticsLabel('p, ketuk untuk mengisi'));
    await tester.pump();
    await tester.tap(find.text('Cek jawaban'));
    await tester.pump();
    return made;
  }

  Future<void> answer(
    WidgetTester tester,
    FakeSandbox sandbox,
    List<bool> passed, {
    bool timedOut = false,
  }) async {
    sandbox
      ..ready()
      ..report(passed, timedOut: timedOut);
    await tester.pumpAndSettle();
  }

  testWidgets('a passing run is right', (tester) async {
    final made = await check(tester);
    expect(made.single.hidden, isTrue);
    expect(made.single.job['code'], '<p>Halo</p>');
    expect(made.single.job['limitMs'], 2000);
    expect(find.text('Mengecek...'), findsOneWidget);
    expect(button(tester).onPressed, isNull);
    await answer(tester, made.single, [true]);
    expect(find.text('Benar!'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
  });

  testWidgets('a failing run is a miss and offers a hint', (tester) async {
    final made = await check(tester);
    await answer(tester, made.single, [false]);
    expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);
    expect(find.text('Minta petunjuk'), findsOneWidget);
  });

  testWidgets('an endless loop is explained', (tester) async {
    final made = await check(tester);
    await answer(tester, made.single, [true], timedOut: true);
    expect(find.text(loopMessage), findsOneWidget);
    expect(find.text('Benar!'), findsNothing);
  });

  testWidgets('a sandbox that never starts is not a miss', (tester) async {
    await check(tester);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(
      find.text('Hasilnya belum bisa dimuat. Coba cek sekali lagi.'),
      findsOneWidget,
    );
    expect(find.text('Minta petunjuk'), findsNothing);
    expect(button(tester).onPressed, isNotNull, reason: 'can try again');
  });

  testWidgets('an edit during a check drops its verdict', (tester) async {
    final made = await check(tester);
    await tester.tap(
      find.bySemanticsLabel('Kotak 1: p, ketuk untuk mengosongkan'),
    );
    await tester.pump();
    await answer(tester, made.single, [true]);
    expect(find.text('Benar!'), findsNothing);
    expect(find.text('Cek jawaban'), findsOneWidget);
  });

  testWidgets('closing during a check is safe', (tester) async {
    final made = await check(tester);
    await tester.tap(find.text('Mengecek...'), warnIfMissed: false);
    await tester.pump();
    expect(made.single.documents, hasLength(1));
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(made.single.disposed, isTrue);
    made.single
      ..ready()
      ..report([true]);
    await tester.pump(const Duration(seconds: 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each step gets its own sandbox', (tester) async {
    final made = await check(
      tester,
      steps: const [_fill, ExplainStep('Selesai.')],
    );
    await answer(tester, made.single, [true]);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Selesai.'), findsOneWidget);
    expect(made.single.disposed, isTrue);
    expect(made, hasLength(1));
  });

  testWidgets('an explanation shows what its code makes', (tester) async {
    final made = FakeSandbox.install();
    await pumpApp(
      tester,
      '/lesson/a/01',
      course: _course(const [
        ExplainStep(
          'Lihat.',
          '<p>hi</p>',
          CodeProgram(language: 'html', code: '<p>hi</p>'),
        ),
        ExplainStep('Tanpa hasil.', '<p>hi</p>'),
      ]),
    );
    expect(find.text('Hasilnya'), findsOneWidget);
    expect(made.single.hidden, isFalse);
    expect(made.single.job['code'], '<p>hi</p>');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Hasilnya'), findsNothing);
    expect(made.single.disposed, isTrue);
  });

  testWidgets('a script without a page shows its console only', (tester) async {
    final made = FakeSandbox.install();
    await pumpApp(
      tester,
      '/lesson/a/01',
      course: _course(const [
        ExplainStep(
          'Lihat.',
          'console.log(1);',
          CodeProgram(language: 'js', code: 'console.log(1);'),
        ),
        CodeEditStep(
          id: 'q1',
          prompt: 'Cetak.',
          hints: ['a'],
          language: 'js',
          starter: '',
          solution: 'console.log(1);',
          checks: [Check(kind: 'noErrors', label: 'a', message: 'b')],
        ),
      ]),
    );
    expect(find.text('Hasilnya'), findsNothing);
    expect(find.byKey(const ValueKey('fake-sandbox')), findsNothing);
    expect(made.single.hidden, isTrue);
    expect(find.text('Belum ada yang dicetak.'), findsOneWidget);
    made.single
      ..ready()
      ..log('Halo');
    await tester.pump();
    expect(find.text('Halo'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hasil'));
    await tester.pumpAndSettle();
    expect(made.last.hidden, isTrue);
    expect(find.text('Konsol'), findsOneWidget);
    expect(find.byKey(const ValueKey('fake-sandbox')), findsNothing);
  });

  testWidgets('css shows the page it works on', (tester) async {
    FakeSandbox.install();
    await pumpApp(
      tester,
      '/lesson/a/01',
      course: _course(const [
        ExplainStep(
          'Lihat.',
          'p {}',
          CodeProgram(language: 'css', code: 'p {}', html: '<p>hi</p>'),
        ),
        CodeEditStep(
          id: 'q1',
          prompt: 'Warnai.',
          hints: ['a'],
          language: 'css',
          html: '<p>ho</p>',
          starter: '',
          solution: 'p { color: red }',
          checks: [Check(kind: 'noErrors', label: 'a', message: 'b')],
        ),
      ]),
    );
    expect(find.text('HTML'), findsOneWidget);
    expect(find.text('CSS'), findsOneWidget);
    expect(find.text('<p>hi</p>'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('HTML'), findsOneWidget);
    expect(find.text('<p>ho</p>'), findsOneWidget);
  });

  testWidgets('a mini project lists its goals and keeps the code', (
    tester,
  ) async {
    FakeSandbox.install();
    final progress = await testStore();
    Future<void> open() => pumpApp(
      tester,
      '/lesson/a/project',
      course: projectCourse(),
      progress: progress,
    );
    TextEditingController code() =>
        tester.widget<EditableText>(find.byType(EditableText)).controller;

    await open();
    expect(find.text('Yang harus ada'), findsOneWidget);
    expect(find.text('Satu judul'), findsOneWidget);
    expect(code().text, '<h1></h1>');
    await tester.enterText(find.byType(EditableText), '<h1>Ra</h1>');
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await open();
    expect(code().text, '<h1>Ra</h1>');

    await progress.clear();
    expect(progress.draftOf('a/project'), isNull, reason: 'signed out');
  });
}
