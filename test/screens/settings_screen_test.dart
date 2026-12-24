import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fake_reminders.dart';
import '../support/fixtures.dart';

void main() {
  late FakeBackend backend;
  late ProgressStore progress;
  late AccountSync account;
  late FakeReminders phone;

  Future<void> open(
    WidgetTester tester, {
    bool signedIn = true,
    bool available = true,
    bool reminders = true,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    progress = await testStore();
    phone = FakeReminders();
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
      reminders: reminders ? phone : null,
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

  testWidgets('a name is saved, greets in Beranda and can be removed', (
    tester,
  ) async {
    await open(tester);
    FilledButton save() => tester.widget(find.byType(FilledButton));
    expect(save().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  Rani ');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect((progress.name, backend.names['nama']), ('Rani', 'Rani'));
    expect(find.text('Tersimpan'), findsOneWidget);
    expect(save().onPressed, isNull);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Rani'), findsOneWidget);
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((progress.name, backend.names['nama']), ('', ''));
  });

  testWidgets('a synced name shows, but not over what is being typed', (
    tester,
  ) async {
    await open(tester);
    String typed() =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;
    await progress.mergeName('Rani');
    await tester.pump();
    expect(typed(), 'Rani');
    await tester.enterText(find.byType(TextField), 'Sar');
    await progress.mergeName('Budi');
    await tester.pump();
    expect(typed(), 'Sar');
  });

  final toggle = find.byType(Switch);
  Future<void> turnOn(WidgetTester tester) async {
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }

  testWidgets('the reminder asks permission only when turned on', (
    tester,
  ) async {
    await open(tester);
    expect(phone.asked, 0);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    await turnOn(tester);
    expect(phone.asked, 1);
    expect(find.text('Pilih jam'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(progress.reminder, isNull, reason: 'cancel leaves it off');

    await turnOn(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(progress.reminder, 19 * 60);
    expect(find.text('Sekitar jam 19.00'), findsOneWidget);

    await tester.ensureVisible(find.text('Ganti jam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti jam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(progress.reminder, 19 * 60);

    await turnOn(tester);
    expect(progress.reminder, isNull);
    expect(find.text('Ganti jam'), findsNothing);
  });

  testWidgets('a refused permission leaves it off and says what to do', (
    tester,
  ) async {
    await open(tester);
    phone.allowed = false;
    await turnOn(tester);
    expect(find.text('Pilih jam'), findsNothing);
    expect(find.textContaining('belum diizinkan'), findsOneWidget);
    expect(progress.reminder, isNull);
  });

  testWidgets('says so when notifications were turned off later', (
    tester,
  ) async {
    await open(tester);
    await progress.setReminder(19 * 60);
    phone.allowed = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('belum diizinkan'), findsOneWidget);
    expect(phone.asked, 0, reason: 'only the switch asks');

    phone.allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('belum diizinkan'), findsNothing);
  });

  testWidgets('no reminder panel where the app cannot send any', (
    tester,
  ) async {
    await open(tester, reminders: false);
    expect(find.text('Pengingat harian'), findsNothing);
  });

  testWidgets('the time picker fits a small screen with large text', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 568), textScale: 1.6);
    await turnOn(tester);
    expect(find.text('Pilih jam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await open(tester, size: const Size(320, 480), textScale: 1.5);
    await finishOffline(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
