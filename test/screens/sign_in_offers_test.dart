import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

const _firstChapter = {'a/01-one', 'a/02-two', 'a/03-three'};

void main() {
  late ProgressStore progress;
  late AccountSync account;

  Future<void> open(
    WidgetTester tester,
    String url, {
    Set<String> done = const {},
    bool available = true,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    progress = await testStore(done);
    account = AccountSync(
      progress,
      backend: available ? FakeBackend() : null,
      xpOf: (_) => 10,
    );
    await pumpApp(
      tester,
      url,
      course: testCourse(secondChapter: true),
      progress: progress,
      account: account,
      size: size,
      textScale: textScale,
    );
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'nama@email.com');
    await tester.tap(find.text('Kirim kode'));
    await tester.pump();
    await tester.pump();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
  }

  for (final url in ['/lesson/b/01-next', '/lesson/b/01-next/done']) {
    testWidgets('$url asks a guest to sign in, then opens the lesson', (
      tester,
    ) async {
      await open(tester, url, done: _firstChapter);
      expect(find.byType(AuthScreen), findsOneWidget);
      await signIn(tester);
      expect(find.byType(AuthScreen), findsNothing);
      expect(find.text('Penjelasan singkat.'), findsOneWidget);
      expect(find.text('Pelajaran selesai!'), findsNothing);
    });
  }

  testWidgets('Beranda says when the next lesson needs an account', (
    tester,
  ) async {
    await open(tester, '/', done: _firstChapter);
    expect(find.text('Lanjutkan pelajaran'), findsNothing);
    await tester.tap(find.text('Masuk untuk lanjut'));
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.text('Penjelasan singkat.'), findsOneWidget);

    await leaveLesson(tester);
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('Beranda is unchanged inside the first chapter', (tester) async {
    await open(tester, '/');
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
    expect(find.text('Masuk untuk lanjut'), findsNothing);
  });

  testWidgets('after a lesson a guest is offered to sign in, and returns', (
    tester,
  ) async {
    await open(tester, '/lesson/a/01-one/done', done: {'a/01-one'});
    expect(find.text('Pelajaran berikutnya'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.text('Pelajaran selesai!'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Masuk'), findsNothing);
  });

  testWidgets('no offer without an account server', (tester) async {
    await open(tester, '/lesson/a/01-one/done', available: false);
    expect(find.text('Masuk'), findsNothing);
  });

  testWidgets('the next chapter asks for an account from the summary', (
    tester,
  ) async {
    await open(tester, '/lesson/a/03-three/done', done: _firstChapter);
    await tester.tap(find.text('Lihat hasil kelas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran berikutnya'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('the summary fits a small screen with large text', (
    tester,
  ) async {
    await open(
      tester,
      '/lesson/a/01-one/done',
      size: const Size(320, 480),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    await progress.markDone('a/01-one');
    await tester.pumpAndSettle();
    expect(find.text('Cukup untuk hari ini!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
