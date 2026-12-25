import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/widgets/symbol_row.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

Future<void> tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text));
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

void main() {
  late FakeBackend backend;
  setUp(() => backend = FakeBackend());

  /// The question of the first lesson.
  Future<void> openQuestion(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    double textScale = 1,
    double keyboard = 0,
    ThemeMode mode = ThemeMode.light,
  }) async {
    final store = await testStore();
    await pumpApp(
      tester,
      '/lesson/a/01-one',
      progress: store,
      account: AccountSync(store, backend: backend, xpOf: (_) => 10),
      size: size,
      textScale: textScale,
      keyboard: keyboard,
      mode: mode,
    );
    expect(find.text('Lapor'), findsNothing, reason: 'nothing to answer yet');
    await tapText(tester, 'Lanjut');
  }

  /// A lesson with one code_edit step, the keyboard open.
  Future<void> openCode(WidgetTester tester) async {
    final store = await testStore();
    await pumpApp(
      tester,
      '/lesson/a/01',
      course: courseOf(const [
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
              steps: [
                CodeEditStep(
                  id: 'c1',
                  prompt: 'Warnai?',
                  hints: ['Petunjuk'],
                  language: 'css',
                  starter: 'p {}',
                  solution: 'p { color: red }',
                  checks: [Check(kind: 'noErrors', label: 'a', message: 'b')],
                ),
              ],
            ),
          ],
        ),
      ]),
      progress: store,
      account: AccountSync(store, backend: backend, xpOf: (_) => 10),
      keyboard: 250,
    );
  }

  testWidgets('a report carries the reason, the story and the answer', (
    tester,
  ) async {
    await openQuestion(tester);
    await tapText(tester, 'Salah');
    await tapText(tester, 'Cek jawaban');
    // Trying another choice does not hide the one that was judged.
    await tapText(tester, 'Benar');
    await tapText(tester, 'Lapor');
    expect(find.text('Ada yang salah di soal ini?'), findsOneWidget);
    expect(find.text('Jawaban terakhirmu ikut dikirim.'), findsOneWidget);
    await tapText(tester, 'Jawabanku harusnya benar');
    await tester.enterText(find.byType(TextField), ' Kok salah? ');
    await tapText(tester, 'Kirim laporan');
    expect(backend.reports, [
      (
        lessonId: 'a/01-one',
        exerciseId: 'q1',
        reason: ReportReason.answer,
        message: 'Kok salah?',
        answer: 'Salah',
      ),
    ]);
    expect(find.text('Makasih, laporanmu sudah terkirim.'), findsOneWidget);
    await tapText(tester, 'Balik ke soal');
    expect(find.text('Makasih, laporanmu sudah terkirim.'), findsNothing);
    expect(find.text('Pilih yang benar?'), findsOneWidget);
  });

  testWidgets('without an answer the sheet does not promise one', (
    tester,
  ) async {
    await openQuestion(tester);
    await tapText(tester, 'Lapor');
    expect(find.text('Jawaban terakhirmu ikut dikirim.'), findsNothing);
    await tapText(tester, 'Ada salah ketik');
    await tapText(tester, 'Kirim laporan');
    expect(backend.reports.single.answer, isNull);
    expect(backend.reports.single.message, '');
  });

  testWidgets('a reason has to be picked', (tester) async {
    await openQuestion(tester);
    await tapText(tester, 'Lapor');
    await tapText(tester, 'Kirim laporan');
    expect(find.text('Pilih dulu salah satu di atas.'), findsOneWidget);
    expect(backend.reports, isEmpty);
    await tapText(tester, 'Lainnya');
    expect(find.text('Pilih dulu salah satu di atas.'), findsNothing);
  });

  for (final (error, words) in [
    (BackendError.offline, 'Belum terkirim. Cek internetmu, lalu coba lagi.'),
    (BackendError.slow, 'Belum terkirim. Cek internetmu, lalu coba lagi.'),
    (
      BackendError.tooMany,
      'Laporan hari ini sudah penuh. Coba lagi besok, ya.',
    ),
    (BackendError.other, 'Belum terkirim. Coba lagi sebentar lagi.'),
  ]) {
    testWidgets('${error.name} keeps the report on screen', (tester) async {
      await openQuestion(tester);
      await tapText(tester, 'Lapor');
      await tapText(tester, 'Lainnya');
      await tester.enterText(find.byType(TextField), 'Gambarnya hilang');
      backend.failWith = error;
      await tapText(tester, 'Kirim laporan');
      expect(find.text(words), findsOneWidget);
      expect(find.text('Gambarnya hilang'), findsOneWidget);

      backend.failWith = null;
      await tapText(tester, 'Kirim laporan');
      expect(backend.reports.single.message, 'Gambarnya hilang');
      expect(backend.reports.single.reason, ReportReason.other);
    });
  }

  testWidgets('one tap sends one report, and closing meanwhile is safe', (
    tester,
  ) async {
    await openQuestion(tester);
    await tapText(tester, 'Lapor');
    await tapText(tester, 'Lainnya');
    backend.holdReport = Completer();
    await tapText(tester, 'Kirim laporan');
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Mengirim...'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Tutup').last);
    await tester.pumpAndSettle();
    expect(find.text('Mengirim...'), findsNothing);
    backend.holdReport!.complete();
    await tester.pumpAndSettle();
    expect(backend.reports, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a report from the editor sends the code, keyboard closed', (
    tester,
  ) async {
    FakeSandbox.install();
    await openCode(tester);
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    await tester.pumpAndSettle();
    expect(tester.widget<SymbolRow>(find.byType(SymbolRow)).language, 'css');

    await tapText(tester, 'Lapor');
    await tapText(tester, 'Lainnya');
    await tapText(tester, 'Kirim laporan');
    expect(backend.reports.single.answer, 'p {}');
    await tapText(tester, 'Balik ke soal');
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isFalse);
  });

  testWidgets('a report during a check is about the code being checked', (
    tester,
  ) async {
    final made = FakeSandbox.install();
    await openCode(tester);
    await tapText(tester, 'Cek jawaban');
    made.single
      ..ready()
      ..report([false]);
    await tester.pumpAndSettle();

    await tapText(tester, 'Kode');
    await tester.enterText(find.byType(EditableText), 'p { color: red }');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cek jawaban'));
    await tester.pump();
    expect(find.text('Mengecek...'), findsOneWidget);
    await tapText(tester, 'Lapor');
    await tapText(tester, 'Lainnya');
    await tapText(tester, 'Kirim laporan');
    expect(backend.reports.single.answer, 'p { color: red }');
  });

  testWidgets('no account server, no button', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await tapText(tester, 'Lanjut');
    expect(find.text('Pilih yang benar?'), findsOneWidget);
    expect(find.text('Lapor'), findsNothing);
  });

  testWidgets('fits a small phone with large text and the keyboard open', (
    tester,
  ) async {
    await openQuestion(
      tester,
      size: const Size(320, 568),
      textScale: 2,
      keyboard: 250,
    );
    await tapText(tester, 'Lapor');
    final label = tester.renderObject<RenderParagraph>(find.text('Catatan'));
    expect(label.didExceedMaxLines, isFalse);
    await tapText(tester, 'Lainnya');
    await tester.enterText(find.byType(TextField), 'x');
    await tester.ensureVisible(find.text('Kirim laporan'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Kirim laporan')).bottom,
      lessThanOrEqualTo(568 - 250),
    );
    expect(tester.takeException(), isNull);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'the ${mode.name} sheet meets the touch and contrast guidelines',
      (tester) async {
        final handle = tester.ensureSemantics();
        await openQuestion(tester, mode: mode);
        await tapText(tester, 'Lapor');
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  }
}
