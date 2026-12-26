import 'package:kodelima/screens/lesson_done_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<void> tapLabel(WidgetTester t, String label) async {
  await t.tap(find.bySemanticsLabel(label));
  await t.pumpAndSettle();
}

/// Puts the parsons lines of a/03-three in the given order and checks.
Future<void> arrange(WidgetTester t, List<String> codes) async {
  for (final c in codes) {
    await tapLabel(t, '$c, ketuk untuk memasukkan');
  }
  await tapText(t, 'Cek jawaban');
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
    expect(find.text('Cukup untuk hari ini!'), findsOneWidget);
    expect(find.text('+10 XP'), findsOneWidget);
    expect(find.text('Streak 1 hari'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Balik ke beranda'),
      findsOneWidget,
    );
    expect(store.isDone('a/01-one'), isTrue);
  });

  testWidgets('the summary leads on until the daily goal is met', (
    tester,
  ) async {
    final store = await testStore();
    await store.setGoal(2);
    await pumpApp(tester, '/lesson/a/01-one', progress: store);
    await finishLesson(tester);
    expect(find.text('Pelajaran selesai!'), findsOneWidget);
    expect(find.text('Target hari ini: 1 dari 2 pelajaran'), findsOneWidget);
    expect(find.textContaining('Streak'), findsNothing);
    await tapText(tester, 'Pelajaran berikutnya');
    expect(find.text('Pelajaran dua'), findsOneWidget);
    await finishLesson(tester);
    expect(find.text('Cukup untuk hari ini!'), findsOneWidget);
    await tapText(tester, 'Oke');
    await tapText(tester, 'Satu lagi');
    expect(find.text('Pelajaran tiga'), findsOneWidget);
  });

  testWidgets('going home stays the main button after the last lesson', (
    tester,
  ) async {
    final store = await testStore({'a/01-one', 'a/02-two'});
    await pumpApp(tester, '/lesson/a/03-three/done', progress: store);
    expect(
      find.widgetWithText(TextButton, 'Balik ke beranda'),
      findsOneWidget,
      reason: 'nothing done today',
    );
    await store.markDone('a/03-three');
    await tester.pumpAndSettle();
    expect(find.text('Balik ke beranda'), findsNothing);
    await tapText(tester, 'Lihat hasil kelas');
    expect(find.text('Kelas Bab A selesai!'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Balik ke beranda'),
      findsOneWidget,
    );
  });

  testWidgets('a repeated lesson meets the goal without XP', (tester) async {
    final store = await testStore({'a/01-one'});
    await pumpApp(tester, '/lesson/a/01-one', progress: store);
    await finishLesson(tester);
    expect(find.text('Cukup untuk hari ini!'), findsOneWidget);
    expect(find.text('+10 XP'), findsNothing);
    expect(find.textContaining('XP-mu tetap'), findsOneWidget);
    await tapText(tester, 'Balik ke beranda');
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('the day a sticker is earned tells of its double XP, and '
      'a lesson in that time earns twice', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var now = DateTime(2026, 1, 1, 12);
    final store = await ProgressStore.load(now: () => now);
    for (var i = 1; i <= 6; i++) {
      now = DateTime(2026, 1, i, 12);
      await store.markDone('a/01-one');
    }
    final news = find.text('XP dobel 30 menit bisa dimulai di Koleksi.');
    now = DateTime(2026, 1, 7, 12);
    await pumpApp(tester, '/lesson/a/01-one', progress: store);
    await finishLesson(tester);
    expect(news, findsOneWidget);
    await tapText(tester, 'Oke');
    expect(news, findsNothing);

    await store.claim('xp-week');
    await tapText(tester, 'Satu lagi');
    await finishLesson(tester);
    expect(find.text('+20 XP, dobel'), findsOneWidget);
  });

  testWidgets('close without history goes home', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await leaveLesson(tester);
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

  testWidgets('switching lessons by URL starts the new lesson fresh', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/lesson/a/01-one',
      progress: await testStore({'a/01-one'}),
    );
    await tapText(tester, 'Lanjut');
    expect(find.text('Pilih yang benar?'), findsOneWidget);
    GoRouter.of(tester.element(find.text('Pilih yang benar?')))
        .go('/lesson/a/02-two');
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('Pilih yang benar?'), findsNothing);
  });

  testWidgets('a question can show code', (tester) async {
    await pumpApp(
      tester,
      '/lesson/a/02-two',
      progress: await testStore({'a/01-one'}),
    );
    await tapText(tester, 'Lanjut');
    expect(find.text('Pilih yang benar?'), findsOneWidget);
    expect(find.text('<h1>Hai</h1>'), findsOneWidget);
  });

  group('hints', () {
    testWidgets('no hint button before a wrong answer', (tester) async {
      await pumpApp(tester, '/lesson/a/01-one');
      await tapText(tester, 'Lanjut');
      expect(find.text('Minta petunjuk'), findsNothing);
      await tapText(tester, 'Salah');
      expect(find.text('Minta petunjuk'), findsNothing);
    });

    testWidgets(
      'hint button appears after a wrong answer and reveals hints one by one',
      (tester) async {
        await pumpApp(
          tester,
          '/lesson/a/03-three',
          progress: await testStore({'a/01-one', 'a/02-two'}),
        );
        await arrange(tester, ['<p>', '</p>', 'Halo']);
        expect(find.text('Belum tepat, coba lagi.'), findsOneWidget);
        await tapText(tester, 'Minta petunjuk');
        expect(find.text('Petunjuk 1'), findsOneWidget);
        expect(find.text('Mulai dari tag pembuka.'), findsOneWidget);
        expect(find.text('Tag penutup di akhir.'), findsNothing);
        await tapText(tester, 'Minta petunjuk');
        expect(find.text('Tag penutup di akhir.'), findsOneWidget);
        expect(find.text('Minta petunjuk'), findsNothing);
      },
    );

    testWidgets('feedback scrolls into view on a short screen', (tester) async {
      await pumpApp(
        tester,
        '/lesson/a/03-three',
        progress: await testStore({'a/01-one', 'a/02-two'}),
        size: const Size(320, 480),
        textScale: 2,
      );
      for (final c in ['<p>', '</p>', 'Halo']) {
        final piece = find.bySemanticsLabel('$c, ketuk untuk memasukkan');
        await tester.scrollUntilVisible(piece, 100);
        await tester.tap(piece);
        await tester.pumpAndSettle();
      }
      // Back to the top, as a learner would be after reading the prompt.
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Cek jawaban');
      expect(
        find.text('Belum tepat, coba lagi.').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Minta petunjuk').hitTestable(), findsOneWidget);
    });

    testWidgets('a drop clears feedback and keeps hints', (tester) async {
      await pumpApp(
        tester,
        '/lesson/a/03-three',
        progress: await testStore({'a/01-one', 'a/02-two'}),
      );
      await arrange(tester, ['<p>', '</p>', 'Halo']);
      await tapText(tester, 'Minta petunjuk');
      final from = find.bySemanticsLabel(
        'Baris 3: Halo, ketuk untuk mengembalikan',
      );
      final r = tester.getRect(
        find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
      );
      final start = tester.getCenter(from);
      final to = Offset(r.center.dx, r.top + r.height / 4);
      final g = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 400));
      for (var i = 1; i <= 5; i++) {
        await g.moveTo(Offset.lerp(start, to, i / 5)!);
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(find.text('Belum tepat, coba lagi.'), findsNothing);
      expect(find.text('Petunjuk 1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Baris 1: Halo, ketuk untuk mengembalikan'),
        findsOneWidget,
      );
    });

    testWidgets('hints stay after editing the answer', (tester) async {
      await pumpApp(
        tester,
        '/lesson/a/03-three',
        progress: await testStore({'a/01-one', 'a/02-two'}),
      );
      await arrange(tester, ['<p>', '</p>', 'Halo']);
      await tapText(tester, 'Minta petunjuk');
      await tapLabel(tester, 'Baris 3: Halo, ketuk untuk mengembalikan');
      expect(find.text('Belum tepat, coba lagi.'), findsNothing);
      expect(find.text('Mulai dari tag pembuka.'), findsOneWidget);
    });

    testWidgets('next step resets hints', (tester) async {
      await pumpApp(
        tester,
        '/lesson/a/03-three',
        progress: await testStore({'a/01-one', 'a/02-two'}),
      );
      await arrange(tester, ['<p>', '</p>', 'Halo']);
      await tapText(tester, 'Minta petunjuk');
      await tapLabel(tester, 'Baris 3: Halo, ketuk untuk mengembalikan');
      await tapLabel(tester, 'Baris 2: </p>, ketuk untuk mengembalikan');
      await arrange(tester, ['Halo', '</p>']);
      expect(find.text('Benar!'), findsOneWidget);
      await tapText(tester, 'Lanjut');
      expect(find.text('Lengkapi tagnya?'), findsOneWidget);
      expect(find.text('Mulai dari tag pembuka.'), findsNothing);
      expect(find.text('Minta petunjuk'), findsNothing);
    });
  });

  testWidgets('parsons then fill_blank reach the summary', (tester) async {
    await pumpApp(
      tester,
      '/lesson/a/03-three',
      progress: await testStore({'a/01-one', 'a/02-two'}),
    );
    await arrange(tester, ['<p>', 'Halo', '</p>']);
    expect(find.text('Benar!'), findsOneWidget);
    await tapText(tester, 'Lanjut');
    await tapLabel(tester, 'p, ketuk untuk mengisi');
    expect(button(tester).onPressed, isNull);
    await tapLabel(tester, 'p, ketuk untuk mengisi');
    await tapText(tester, 'Cek jawaban');
    expect(find.text('Benar!'), findsOneWidget);
    await tapText(tester, 'Lanjut');
    expect(find.text('Cukup untuk hari ini!'), findsOneWidget);
    expect(find.text('Satu lagi'), findsNothing, reason: 'the last lesson');
  });
}
