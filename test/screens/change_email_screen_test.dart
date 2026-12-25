import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/change_email_screen.dart';
import 'package:kodelima/screens/settings_account_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late FakeBackend backend;
  late ProgressStore progress;
  late AccountSync account;

  Future<void> signIn() async {
    progress = await testStore({'a/01-one'});
    await progress.adopt('lama');
    backend = FakeBackend(userId: 'lama');
    account = AccountSync(progress, backend: backend, xpOf: (_) => 10);
  }

  Future<void> open(
    WidgetTester tester, {
    String url = '/settings/account',
    Size size = const Size(390, 844),
    double textScale = 1,
  }) => pumpApp(
    tester,
    url,
    progress: progress,
    account: account,
    size: size,
    textScale: textScale,
  );

  Future<void> submit(WidgetTester tester, String text, String button) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.widgetWithText(FilledButton, button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> start(WidgetTester tester) async {
    await signIn();
    await open(tester, url: '/settings/email');
    await submit(tester, ' Baru@Example.com ', 'Kirim kode');
  }

  testWidgets('both codes move the account, and the progress stays', (
    tester,
  ) async {
    await signIn();
    await open(tester);
    await tester.tap(find.text('Ganti email'));
    await tester.pumpAndSettle();
    await submit(tester, ' Baru@Example.com ', 'Kirim kode');
    expect(backend.changesSentTo, ['baru@example.com']);

    expect(find.textContaining('lama@example.com'), findsOneWidget);
    await submit(tester, '123456', 'Lanjut');
    expect(account.email, 'lama@example.com');

    expect(find.textContaining('baru@example.com'), findsOneWidget);
    await submit(tester, '123 456', 'Ganti email');
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsScreen), findsOneWidget);
    expect(find.text('baru@example.com'), findsOneWidget);
    expect(progress.owner, 'lama');
    expect(progress.done, {'a/01-one'});
  });

  testWidgets('the address is checked before anything is sent', (tester) async {
    await signIn();
    await open(tester, url: '/settings/email');
    await submit(tester, 'baru@', 'Kirim kode');
    expect(find.text('Emailnya belum lengkap'), findsOneWidget);
    await submit(tester, 'LAMA@example.com', 'Kirim kode');
    expect(find.text('Itu emailmu yang sekarang'), findsOneWidget);
    expect(backend.changesSentTo, isEmpty);
  });

  testWidgets('an address of another account can be corrected', (tester) async {
    await signIn();
    backend.failWith = BackendError.emailTaken;
    await open(tester, url: '/settings/email');
    await submit(tester, 'baru@example.com', 'Kirim kode');
    expect(find.text('Email itu sudah dipakai akun lain'), findsOneWidget);
    expect(find.text('Email baru'), findsOneWidget);

    // Nothing is waiting, so opening it again starts over.
    await open(tester, url: '/settings/email');
    expect(find.text('Email baru'), findsOneWidget);
  });

  testWidgets('a wrong code keeps its step', (tester) async {
    await start(tester);
    await submit(tester, '12', 'Lanjut');
    expect(find.text('Kodenya belum lengkap'), findsOneWidget);
    await submit(tester, '000000', 'Lanjut');
    expect(find.text('Kodenya salah atau sudah kedaluwarsa'), findsOneWidget);
    expect(find.text('Kode dari email lama'), findsOneWidget);
    await submit(tester, '123456', 'Lanjut');
    await submit(tester, '000000', 'Ganti email');
    expect(find.text('Kode dari email baru'), findsOneWidget);
    expect(account.email, 'lama@example.com');
  });

  testWidgets('new codes start over at the old address', (tester) async {
    await start(tester);
    await submit(tester, '123456', 'Lanjut');
    expect(find.text('Kode dari email baru'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.text('Kirim ulang dua kode'));
    await tester.pump();
    await tester.pump();
    expect(backend.changesSentTo, hasLength(2));
    expect(find.text('Kode dari email lama'), findsOneWidget);
    expect(find.textContaining('detik lagi'), findsOneWidget);
  });

  testWidgets('another address waits as long as a resend does', (tester) async {
    await start(tester);
    await tester.tap(find.text('Pakai alamat lain'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'lain@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(backend.changesSentTo, ['baru@example.com']);
    final button = find.widgetWithText(FilledButton, 'Kirim kode');
    expect(button, findsNothing);
    expect(find.textContaining('detik lagi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(button);
    await tester.pump();
    expect(backend.changesSentTo, ['baru@example.com', 'lain@example.com']);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('a refusal for asking too often starts the wait', (tester) async {
    await signIn();
    backend.failWith = BackendError.tooMany;
    await open(tester, url: '/settings/email');
    await submit(tester, 'baru@example.com', 'Kirim kode');
    expect(find.textContaining('Terlalu sering'), findsOneWidget);
    expect(find.textContaining('detik lagi'), findsOneWidget);
  });

  testWidgets('continues where it was after the app was closed', (
    tester,
  ) async {
    await start(tester);
    await open(tester, url: '/settings/email');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Kode dari email lama'), findsOneWidget);
    await submit(tester, '123456', 'Lanjut');
    await open(tester, url: '/settings/email');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Kode dari email baru'), findsOneWidget);

    await tester.tap(find.text('Pakai alamat lain'));
    await tester.pumpAndSettle();
    expect(find.text('Email baru'), findsOneWidget);
    await open(tester, url: '/settings/email');
    expect(find.text('Email baru'), findsOneWidget);
  });

  testWidgets('a waiting change is not offered to another account', (
    tester,
  ) async {
    await start(tester);
    await account.signOut(discardUnsent: true);
    await account.verifyCode(
      'lain@example.com',
      '123456',
      confirmDiscard: (_) async => true,
    );
    await open(tester, url: '/settings/email');
    expect(find.text('Email baru'), findsOneWidget);
  });

  testWidgets('a change that went through unnoticed is finished', (
    tester,
  ) async {
    await start(tester);
    backend.email = 'baru@example.com';
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.text('Kirim ulang dua kode'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsScreen), findsOneWidget);
    expect(find.text('baru@example.com'), findsOneWidget);
  });

  testWidgets('a resend whose answer got lost never ends in a false success', (
    tester,
  ) async {
    await start(tester);
    await submit(tester, '123456', 'Lanjut');
    await tester.pump(const Duration(seconds: 61));
    backend.loseAnswer = true;
    await tester.tap(find.text('Kirim ulang dua kode'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kode dari email baru'), findsOneWidget);

    // The server started over, so this is only the first of two codes.
    await submit(tester, '123456', 'Ganti email');
    expect(account.email, 'lama@example.com');
    expect(find.text('Kode dari email lama'), findsOneWidget);
    await submit(tester, '123456', 'Lanjut');
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsScreen), findsOneWidget);
    expect(account.email, 'baru@example.com');
  });

  testWidgets('a last code whose answer came late is not refused', (
    tester,
  ) async {
    await start(tester);
    await submit(tester, '123456', 'Lanjut');
    backend.loseAnswer = true;
    await submit(tester, '123456', 'Ganti email');
    expect(find.textContaining('Nggak ada internet'), findsOneWidget);
    await submit(tester, '123456', 'Ganti email');
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsScreen), findsOneWidget);
  });

  testWidgets('a session that ends meanwhile leads back to Akun', (
    tester,
  ) async {
    await signIn();
    await open(tester, url: '/settings/email');
    backend.endSession();
    await submit(tester, 'baru@example.com', 'Kirim kode');
    await tester.pumpAndSettle();
    expect(find.text('Sesimu habis'), findsOneWidget);
    expect(backend.changesSentTo, isEmpty);
  });

  testWidgets('needs a live session', (tester) async {
    await signIn();
    await open(tester);
    expect(find.text('Ganti email'), findsOneWidget);
    // Two-step verification and the phone number.
    expect(find.text('Segera hadir'), findsNWidgets(2));
    backend.endSession();
    await tester.pumpAndSettle();
    expect(find.text('Ganti email'), findsNothing);
    await open(tester, url: '/settings/email');
    expect(find.byType(ChangeEmailScreen), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await signIn();
    await open(
      tester,
      url: '/settings/email',
      size: const Size(320, 568),
      textScale: 2,
    );
    await tester.enterText(find.byType(TextField), 'baru@example.com');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kirim kode'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kirim kode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Kode dari email lama'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
