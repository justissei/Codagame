import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/screens/exam_screen.dart';
import 'package:kodelima/screens/lesson_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

const _fill = FillBlankStep(
  id: 'f',
  prompt: 'Lengkapi?',
  hints: ['Petunjuk'],
  template: '<___>Halo</p>',
  tokens: ['h1', 'p'],
  checks: [Check(kind: 'tagsClosed', label: 'Cocok', message: 'Belum')],
  solution: ['p'],
);

/// Two classes; the exam of the first has 6 choices, then 4 that run.
Course _course() {
  Lesson lesson(String id, LessonStep step) => Lesson(
    id: id,
    title: 'Pelajaran $id',
    icon: Icons.code,
    minutes: 3,
    xp: 10,
    steps: [step],
  );
  Chapter chapter(String id, int size) => Chapter(
    id: id,
    title: 'Kelas $id',
    icon: Icons.code,
    description: 'Desc',
    miniProject: 'Proyek',
    lessons: [
      for (var i = 0; i < size; i++)
        lesson(
          '$id/$i',
          i < 6
              ? MultipleChoiceStep(
                  id: 'q',
                  prompt: 'Soal $i?',
                  hints: const ['Petunjuk'],
                  choices: const [Choice('x', 'Salah'), Choice('y', 'Benar')],
                  answerId: 'y',
                )
              : _fill,
        ),
    ],
  );
  return courseOf([chapter('a', 10), chapter('b', 1)]);
}

void main() {
  late ProgressStore progress;
  late List<FakeSandbox> sandboxes;

  Future<void> open(WidgetTester tester, {FakeBackend? backend}) async {
    sandboxes = FakeSandbox.install();
    progress = await testStore();
    await pumpApp(
      tester,
      '/class/a?from=path',
      course: _course(),
      progress: progress,
      account: AccountSync(progress, backend: backend, xpOf: (_) => 10),
    );
    await tester.tap(find.text('Sudah bisa? Ambil ujian'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai ujian'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    // Right after a question the buttons ignore taps.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Fills the blank and hands in; the test then plays the sandbox.
  Future<void> run(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.bySemanticsLabel('p, ketuk untuk mengisi'));
    await tester.pump();
    await tester.tap(find.text('Jawab'));
    await tester.pump();
  }

  /// Answers everything, the first [wrong] questions wrongly.
  Future<void> answerAll(WidgetTester tester, {required int wrong}) async {
    for (var i = 0; i < 10; i++) {
      expect(find.text('Soal ${i + 1} dari 10'), findsOneWidget);
      if (i < 6) {
        await tap(tester, i < wrong ? 'Salah' : 'Benar');
        await tap(tester, 'Jawab');
      } else {
        await run(tester);
        sandboxes.last
          ..ready()
          ..report([true]);
        await tester.pumpAndSettle();
      }
      expect(find.text('Benar!'), findsNothing);
      expect(find.textContaining('Belum tepat'), findsNothing);
      expect(find.text('Minta petunjuk'), findsNothing);
    }
  }

  testWidgets('8 right passes and leads to the next class', (tester) async {
    await open(tester);
    await answerAll(tester, wrong: 2);
    expect(find.text('Kamu lulus!'), findsOneWidget);
    expect(find.text('8 dari 10 soal benar'), findsOneWidget);
    expect(progress.skipped, {'a'});
    expect(progress.done, isEmpty);
    expect(progress.doneToday, 0);
    await tap(tester, 'Lanjut ke Kelas b');
    expect(find.byType(ClassScreen), findsOneWidget);
    expect(find.text('Mulai belajar'), findsOneWidget);
  });

  testWidgets('7 right does not, and says where to look', (tester) async {
    await open(tester);
    await answerAll(tester, wrong: 3);
    expect(find.text('Belum lulus kali ini'), findsOneWidget);
    expect(find.text('7 dari 10 soal benar'), findsOneWidget);
    expect(find.textContaining('Pelajaran a/'), findsNWidgets(3));
    expect(progress.skipped, isEmpty);
    await tap(tester, 'Coba lagi');
    expect(find.text('Soal 1 dari 10'), findsOneWidget);
    await answerAll(tester, wrong: 6);
    await tap(tester, 'Mulai belajar');
    expect(find.byType(LessonScreen), findsOneWidget);
  });

  testWidgets('a double tap on Jawab does not touch the next question', (
    tester,
  ) async {
    sandboxes = FakeSandbox.install();
    const code = CodeEditStep(
      id: 'c',
      prompt: 'Tulis?',
      hints: ['Petunjuk'],
      language: 'html',
      starter: '<p>',
      solution: '<p></p>',
      checks: [Check(kind: 'tagsClosed', label: 'Cocok', message: 'Belum')],
    );
    final course = _course();
    course.chapters.first.lessons[6] = Lesson(
      id: 'a/6',
      title: 'Pelajaran a/6',
      icon: Icons.code,
      minutes: 3,
      xp: 10,
      steps: const [code],
    );
    await pumpApp(tester, '/exam/a', course: course);
    for (var i = 0; i < 6; i++) {
      await tap(tester, 'Benar');
      if (i < 5) await tap(tester, 'Jawab');
    }
    await tester.tap(find.text('Jawab'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('Jawab'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Soal 7 dari 10'), findsOneWidget);
    expect(find.text('Mengecek...'), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
  });

  testWidgets('a sandbox that does not start is not a wrong answer', (
    tester,
  ) async {
    await open(tester);
    for (var i = 0; i < 6; i++) {
      await tap(tester, 'Benar');
      await tap(tester, 'Jawab');
    }
    await run(tester);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.textContaining('tidak dihitung salah'), findsOneWidget);
    expect(find.text('Soal 7 dari 10'), findsOneWidget);
    await tester.tap(find.text('Jawab'));
    await tester.pump();
    sandboxes.last
      ..ready()
      ..report([true]);
    await tester.pumpAndSettle();
    expect(find.text('Soal 8 dari 10'), findsOneWidget);
  });

  testWidgets('leaving asks first, and a report can be sent', (tester) async {
    final backend = FakeBackend();
    await open(tester, backend: backend);
    await tap(tester, 'Lapor');
    await tap(tester, 'Lainnya');
    await tap(tester, 'Kirim laporan');
    expect(backend.reports.single.lessonId, 'a/0');
    await tap(tester, 'Balik ke soal');
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kamu di soal 1 dari 10.'), findsOneWidget);
    await tap(tester, 'Lanjut ujian');
    expect(find.byType(ExamScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    await tap(tester, 'Keluar');
    expect(find.byType(ExamScreen), findsNothing);
    expect(find.byType(ClassScreen), findsOneWidget);
  });

  testWidgets('the address of an exam that is not open leads to the class', (
    tester,
  ) async {
    await pumpApp(tester, '/exam/b', course: _course());
    expect(find.byType(ClassScreen), findsOneWidget);
    expect(find.text('Buka Kelas a'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    FakeSandbox.install();
    await pumpApp(
      tester,
      '/exam/a',
      course: _course(),
      size: const Size(320, 480),
      textScale: 2,
      mode: ThemeMode.dark,
    );
    expect(find.byType(ExamScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
