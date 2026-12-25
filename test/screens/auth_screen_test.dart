import 'dart:async';

import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late FakeBackend backend;
  late ProgressStore progress;
  late AccountSync account;

  Future<void> setUpAccount({String? pending, Duration? sentAgo}) async {
    progress = await testStore({'a/01-one'});
    if (pending != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sign_in_email', pending);
      await prefs.setInt(
        'sign_in_sent_at',
        DateTime.now().subtract(sentAgo!).millisecondsSinceEpoch,
      );
    }
    backend = FakeBackend();
    account = AccountSync(progress, backend: backend, xpOf: (_) => 10);
  }

  Future<void> open(
    WidgetTester tester, {
    String url = '/auth',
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

  Future<void> sendTo(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField), email);
    await tester.tap(find.text('Kirim kode'));
    await tester.pump();
    await tester.pump();
  }

  TextField field(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  testWidgets('an incomplete email is caught before sending', (tester) async {
    await setUpAccount();
    await open(tester);
    expect(field(tester).keyboardType, TextInputType.emailAddress);
    for (final bad in ['', 'nama', 'nama@', 'nama@email', 'a b@email.com']) {
      await sendTo(tester, bad);
      expect(find.text('Emailnya belum lengkap'), findsOneWidget, reason: bad);
    }
    expect(backend.codesSentTo, isEmpty);
  });

  testWidgets('sends to the tidied address, then asks for the code', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester);
    await sendTo(tester, ' Nama@Email.com ');
    expect(backend.codesSentTo, ['nama@email.com']);
    expect(find.textContaining('nama@email.com'), findsOneWidget);

    final code = field(tester);
    expect(code.keyboardType, TextInputType.number);
    expect(code.autofillHints, contains(AutofillHints.oneTimeCode));
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('a code with spaces signs in and brings progress along', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    await tester.enterText(find.byType(TextField), '12 34 56');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(account.signedIn, isTrue);
    expect(find.byType(AuthScreen), findsNothing);
    expect(backend.rows['nama']!.keys, {'a/01-one'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('sign_in_email'), isFalse);
  });

  testWidgets('the keyboard action submits too', (tester) async {
    await setUpAccount();
    await open(tester);
    await tester.enterText(find.byType(TextField), 'nama@email.com');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
  });

  testWidgets('a short code is caught, 6 to 10 digits go through', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    for (final short in ['', '12345', '12345678901']) {
      await tester.enterText(find.byType(TextField), short);
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();
      expect(find.text('Kodenya belum lengkap'), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), '12345678');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kodenya salah atau sudah kedaluwarsa'), findsOneWidget);
    expect(field(tester).controller!.text, '12345678');
  });

  const messages = {
    BackendError.offline: 'Nggak ada internet. Coba lagi nanti',
    BackendError.tooMany: 'Terlalu sering mencoba. Tunggu sebentar ya',
    BackendError.badEmail: 'Emailnya nggak bisa dipakai. Cek lagi ya',
    BackendError.other: 'Ada yang salah. Coba lagi',
  };
  for (final MapEntry(key: error, value: message) in messages.entries) {
    testWidgets('${error.name} is explained next to the field', (tester) async {
      await setUpAccount();
      await open(tester);
      backend.failWith = error;
      await sendTo(tester, 'nama@email.com');
      expect(field(tester).decoration!.errorText, message);
      expect(field(tester).controller!.text, 'nama@email.com');

      backend.failWith = null;
      await tester.tap(find.text('Kirim kode'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Kode dari email'), findsOneWidget);
    });
  }

  testWidgets('a slow answer to sending still offers the code field', (
    tester,
  ) async {
    await setUpAccount();
    backend.failWith = BackendError.slow;
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    expect(find.text('Cek emailmu'), findsOneWidget);
    expect(
      find.text('Internetnya lambat. Kalau kodenya sudah ada, coba lagi'),
      findsOneWidget,
    );
  });

  testWidgets('the address is remembered while sending, not after a refusal', (
    tester,
  ) async {
    await setUpAccount();
    final hold = backend.holdCode = Completer();
    backend.failWith = BackendError.badEmail;
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('sign_in_email'), 'nama@email.com');

    hold.complete();
    await tester.pumpAndSettle();
    expect(prefs.containsKey('sign_in_email'), isFalse);
  });

  testWidgets('a refused resend keeps the first code usable', (tester) async {
    await setUpAccount(
      pending: 'nama@email.com',
      sentAgo: const Duration(minutes: 5),
    );
    await open(tester);
    backend.failWith = BackendError.tooMany;
    await tester.tap(find.text('Kirim ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Cek emailmu'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('sign_in_email'), 'nama@email.com');
  });

  testWidgets('sends once however often it is tapped', (tester) async {
    await setUpAccount();
    await open(tester);
    final hold = backend.holdCode = Completer();
    await tester.enterText(find.byType(TextField), 'nama@email.com');
    await tester.tap(find.text('Kirim kode'));
    await tester.pump();
    expect(find.text('Mengirim...'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    hold.complete();
    await tester.pump();
    await tester.pump();
    expect(backend.codesSentTo, hasLength(1));
  });

  testWidgets('another code can be asked for after 60 seconds', (tester) async {
    await setUpAccount();
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    TextButton resend() => tester.widget<TextButton>(
      find.ancestor(
        of: find.textContaining('Kirim ulang'),
        matching: find.byType(TextButton),
      ),
    );
    expect(resend().onPressed, isNull);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(resend().onPressed, isNotNull);
    await tester.tap(find.text('Kirim ulang'));
    await tester.pump();
    await tester.pump();
    expect(backend.codesSentTo, hasLength(2));
    expect(resend().onPressed, isNull);
  });

  testWidgets('after a restart the code step is still there', (tester) async {
    await setUpAccount(
      pending: 'nama@email.com',
      sentAgo: const Duration(minutes: 5),
    );
    await open(tester);
    expect(find.text('Kode dari email'), findsOneWidget);
    expect(find.text('Kirim ulang'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
  });

  testWidgets('after an hour it starts over', (tester) async {
    await setUpAccount(
      pending: 'nama@email.com',
      sentAgo: const Duration(minutes: 61),
    );
    await open(tester);
    expect(find.text('Kirim kode'), findsOneWidget);
  });

  testWidgets('"Ganti email" goes back and forgets the address', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    await tester.tap(find.text('Ganti email'));
    await tester.pump();
    expect(find.text('Kirim kode'), findsOneWidget);
    expect(field(tester).controller!.text, 'nama@email.com');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('sign_in_email'), isFalse);
  });

  group('with a password', () {
    Future<void> fill(WidgetTester tester, String email, String pass) async {
      await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
      await tester.enterText(find.widgetWithText(TextField, 'Password'), pass);
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
    }

    String? errorOf(WidgetTester tester, String label) => tester
        .widget<TextField>(find.widgetWithText(TextField, label))
        .decoration!
        .errorText;

    testWidgets('signs in and brings progress along', (tester) async {
      await setUpAccount();
      backend.passwords['nama@email.com'] = 'rahasia 12';
      await open(tester);
      await tester.tap(find.text('Pakai password'));
      await tester.pumpAndSettle();
      await fill(tester, ' Nama@Email.com', 'rahasia 12');
      expect(find.byType(AuthScreen), findsNothing);
      expect(account.signedIn, isTrue);
      expect(backend.rows['nama']!.keys, {'a/01-one'});
      expect(backend.codesSentTo, isEmpty);
    });

    testWidgets('each mistake shows under its own field', (tester) async {
      await setUpAccount();
      await open(tester);
      await tester.tap(find.text('Pakai password'));
      await tester.pumpAndSettle();
      await fill(tester, 'nama', 'x');
      expect(errorOf(tester, 'Email'), 'Emailnya belum lengkap');
      expect(errorOf(tester, 'Password'), isNull);
      await fill(tester, 'nama@email.com', '');
      expect(errorOf(tester, 'Email'), isNull);
      expect(errorOf(tester, 'Password'), 'Passwordnya belum diisi');
      await fill(tester, 'nama@email.com', 'salah');
      expect(errorOf(tester, 'Password'), startsWith('Email atau password'));

      // Forgotten: the code still works, with the address kept.
      await tester.tap(find.text('Lupa password? Pakai kode'));
      await tester.pumpAndSettle();
      expect(field(tester).controller!.text, 'nama@email.com');
      expect(field(tester).decoration!.errorText, isNull);
      expect(find.text('Kirim kode'), findsOneWidget);
    });

    testWidgets('it is hidden until asked', (tester) async {
      await setUpAccount();
      await open(tester);
      await tester.tap(find.text('Pakai password'));
      await tester.pumpAndSettle();
      bool hidden() => tester
          .widget<TextField>(find.widgetWithText(TextField, 'Password'))
          .obscureText;
      expect(hidden(), isTrue);
      await tester.tap(find.byTooltip('Lihat password'));
      await tester.pump();
      expect(hidden(), isFalse);
      await tester.tap(find.byTooltip('Sembunyikan password'));
      await tester.pump();
      expect(hidden(), isTrue);
    });

    testWidgets('fits a small screen with large text', (tester) async {
      await setUpAccount();
      await open(tester, size: const Size(320, 480), textScale: 2);
      await tester.ensureVisible(find.text('Pakai password'));
      await tester.tap(find.text('Pakai password'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('where it goes afterwards', () {
    Future<void> signInAt(WidgetTester tester, String url) async {
      await setUpAccount();
      await open(tester, url: url);
      await sendTo(tester, 'nama@email.com');
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthScreen), findsNothing);
    }

    testWidgets('to the lesson that asked for it', (tester) async {
      await signInAt(tester, '/auth?next=%2Flesson%2Fa%2F02-two');
      expect(find.text('Lanjut'), findsOneWidget);
    });

    for (final url in ['/auth', '/auth?next=https%3A%2F%2Fevil.example']) {
      testWidgets('$url: to Pengaturan', (tester) async {
        await signInAt(tester, url);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Pengaturan'), findsWidgets);
      });
    }
  });

  testWidgets('someone already signed in is sent to Pengaturan', (
    tester,
  ) async {
    await setUpAccount();
    backend.userId = 'nama';
    await progress.adopt('nama');
    await open(tester);
    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('an ended session can sign in again', (tester) async {
    await setUpAccount();
    await progress.adopt('nama');
    await open(tester);
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets("another account's unsent lessons are asked about first", (
    tester,
  ) async {
    await setUpAccount();
    await progress.adopt('lama');
    await open(tester);
    await sendTo(tester, 'nama@email.com');
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 pelajaran'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(progress.owner, 'lama');
    expect(progress.done, {'a/01-one'});
    expect(find.text('Kirim kode'), findsOneWidget);
  });

  testWidgets('closing goes back to Beranda when opened directly', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('small screens and large text fit, on both steps', (
    tester,
  ) async {
    await setUpAccount();
    await open(tester, size: const Size(320, 480), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Kirim kode'));
    await sendTo(tester, 'nama.yang.cukup.panjang@perusahaan-contoh.co.id');
    await tester.ensureVisible(find.text('Ganti email'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('screen readers hear a title and a labelled field', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await setUpAccount();
    await open(tester);
    expect(
      tester.getSemantics(find.widgetWithText(Semantics, 'Masuk').first),
      isSemantics(label: 'Masuk', isHeader: true),
    );
    expect(find.bySemanticsLabel('Email'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
