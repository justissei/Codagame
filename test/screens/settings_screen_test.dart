import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late FakeBackend backend;
  late ProgressStore progress;
  late AccountSync account;

  Future<void> open(
    WidgetTester tester, {
    bool signedIn = true,
    bool available = true,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    progress = await testStore();
    backend = FakeBackend(userId: signedIn ? 'nama' : null);
    if (signedIn) await progress.adopt('nama');
    account = AccountSync(
      progress,
      backend: available ? backend : null,
      xpOf: (_) => 10,
    );
    await pumpApp(
      tester,
      '/settings',
      progress: progress,
      account: account,
      size: size,
      textScale: textScale,
    );
  }

  Future<void> finishOffline(WidgetTester tester) async {
    backend.failWith = BackendError.offline;
    await progress.markDone('a/01-one');
    await tester.pumpAndSettle();
  }

  testWidgets('a guest can go and sign in', (tester) async {
    await open(tester, signedIn: false);
    expect(find.text('Keluar'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('shows the account and that all is saved', (tester) async {
    await open(tester);
    expect(find.text('nama@example.com'), findsOneWidget);
    expect(find.text('Semua progres tersimpan'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsNothing);
  });

  testWidgets('shows how much is waiting, until it is sent', (tester) async {
    await open(tester);
    await finishOffline(tester);
    expect(find.textContaining('1 pelajaran belum terkirim'), findsOneWidget);

    backend.failWith = null;
    await account.sync();
    await tester.pump();
    expect(find.text('Semua progres tersimpan'), findsOneWidget);
  });

  testWidgets('says so when the account could not be read', (tester) async {
    await open(tester);
    backend.failWith = BackendError.offline;
    await account.sync();
    await tester.pump();
    expect(find.text('Semua progres tersimpan'), findsNothing);
    expect(find.textContaining('Belum tersambung'), findsOneWidget);
  });

  testWidgets('an ended session asks to sign in again', (tester) async {
    await open(tester);
    backend.endSession();
    await tester.pumpAndSettle();
    expect(find.text('Sesimu habis'), findsOneWidget);
    await tester.tap(find.text('Masuk lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('Keluar signs out at once when all is sent', (tester) async {
    await open(tester);
    await progress.markDone('a/01-one');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(account.signedIn, isFalse);
    expect(progress.done, isEmpty);
    expect(backend.rows['nama']!.keys, {'a/01-one'});
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('Keluar offline warns; Batal keeps, Tetap keluar removes', (
    tester,
  ) async {
    await open(tester);
    await finishOffline(tester);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
    expect(progress.done, {'a/01-one'});

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tetap keluar'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isFalse);
    expect(progress.done, isEmpty);
  });

  testWidgets('without an account server there is no account panel', (
    tester,
  ) async {
    await open(tester, signedIn: false, available: false);
    expect(find.text('Pengaturan'), findsWidgets);
    expect(find.text('Masuk'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('the daily goal can be changed and reaches the account', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('Pelindung streak: 0 dari 2'), findsOneWidget);
    final three = find.bySemanticsLabel('3 pelajaran');
    expect(tester.getSize(find.byType(SegmentedButton<int>)).height, 48);
    await tester.tap(three);
    await tester.pumpAndSettle();
    expect(progress.goal, 3);
    expect(backend.goals['nama'], 3);
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {3},
    );
  });

  testWidgets('a guest without a server can set the goal too', (tester) async {
    await open(tester, signedIn: false, available: false);
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(progress.goal, 5);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await open(tester, size: const Size(320, 480), textScale: 1.5);
    await finishOffline(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
