import 'package:codagame/screens/lesson_done_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

FilledButton button(WidgetTester t) =>
    t.widget<FilledButton>(find.byType(FilledButton));

Future<void> tapText(WidgetTester t, String text) async {
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

/// Explain step, then answers the question right and continues.
Future<void> finishLesson(WidgetTester t) async {
  await tapText(t, 'Lanjut');
  await tapText(t, 'Benar');
  await tapText(t, 'Cek jawaban');
  await tapText(t, 'Lanjut');
}

void main() {
  testWidgets('explain then question flow', (tester) async {
    final store = await testStore();
    await pumpApp(tester, '/lesson/a/01-one', progress: store);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    await tapText(tester, 'Lanjut');

    expect(find.text('Pilih yang benar?'), findsOneWidget);
    expect(button(tester).onPressed, isNull, reason: 'disabled until a pick');

    await tapText(tester, 'Salah');
    await tapText(tester, 'Cek jawaban');
    expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);

    await tapText(tester, 'Benar');
    expect(find.text('Belum tepat, coba lagi.'), findsNothing);
    await tapText(tester, 'Cek jawaban');
    expect(find.text('Benar!'), findsOneWidget);

    await tapText(tester, 'Lanjut');
    expect(find.text('Pelajaran selesai!'), findsOneWidget);
    expect(find.text('+10 XP'), findsOneWidget);
    expect(store.isDone('a/01-one'), isTrue);
  });

  testWidgets('next lesson button opens lesson 2', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await finishLesson(tester);
    await tapText(tester, 'Pelajaran berikutnya');
    expect(find.text('Pelajaran dua'), findsOneWidget);
  });

  testWidgets('last lesson has no next button', (tester) async {
    await pumpApp(tester, '/lesson/a/02-two');
    await finishLesson(tester);
    expect(find.text('Pelajaran selesai!'), findsOneWidget);
    expect(find.text('Pelajaran berikutnya'), findsNothing);
  });

  testWidgets('close without history goes home', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('double tap finishes once', (tester) async {
    final store = await testStore();
    await pumpApp(tester, '/lesson/a/01-one', progress: store);
    await tapText(tester, 'Lanjut');
    await tapText(tester, 'Benar');
    await tapText(tester, 'Cek jawaban');
    await tester.tap(find.text('Lanjut'));
    await tester.tap(find.text('Lanjut'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(store.done, hasLength(1));
    expect(find.byType(LessonDoneScreen), findsOneWidget);
  });

  testWidgets('wrong answer feedback has icon and text', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await tapText(tester, 'Lanjut');
    await tapText(tester, 'Salah');
    await tapText(tester, 'Cek jawaban');
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);
  });
}
