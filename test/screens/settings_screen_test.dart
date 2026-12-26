import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/screens/settings_screen.dart';
import 'package:kodelima/store/app_theme_store.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/theme/motion.dart';
import 'package:kodelima/theme/palette.dart';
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
  late AppTheme theme;

  Future<void> open(
    WidgetTester tester,
    String url, {
    bool signedIn = true,
    bool available = true,
    bool reminders = true,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    progress = await testStore();
    phone = FakeReminders();
    theme = AppTheme();
    backend = FakeBackend(userId: signedIn ? 'nama' : null);
    if (signedIn) await progress.adopt('nama');
    account = AccountSync(
      progress,
      backend: available ? backend : null,
      xpOf: (_) => 10,
    );
    await pumpApp(
      tester,
      url,
      progress: progress,
      account: account,
      reminders: reminders ? phone : null,
      appTheme: theme,
      size: size,
      textScale: textScale,
    );
  }

  Future<void> finishOffline(WidgetTester tester) async {
    backend.failWith = BackendError.offline;
    await progress.markDone('a/01-one');
    await tester.pumpAndSettle();
  }

  group('the front page', () {
    testWidgets('sums up a guest', (tester) async {
      await open(tester, '/settings', signedIn: false);
      expect(find.text('Belum masuk'), findsOneWidget);
      expect(find.text('Target 1 pelajaran, pengingat mati'), findsOneWidget);
      expect(find.text('Ikut HP, editor Bawaan'), findsOneWidget);
    });

    testWidgets('follows every change', (tester) async {
      await open(tester, '/settings');
      expect(find.text('nama@example.com'), findsOneWidget);
      await progress.setGoal(3);
      await progress.setReminder(19 * 60);
      await progress.claim('html-basics');
      await progress.setEditorTheme('html-basics');
      await theme.choose(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(find.text('Target 3 pelajaran, pengingat 19.00'), findsOneWidget);
      expect(find.text('Gelap, editor Kebun malam'), findsOneWidget);
    });

    testWidgets('says what the account needs', (tester) async {
      await open(tester, '/settings');
      backend.failWith = BackendError.offline;
      await account.sync();
      await tester.pump();
      expect(find.text('Belum tersambung'), findsOneWidget);
      await finishOffline(tester);
      expect(find.text('1 pelajaran belum terkirim'), findsOneWidget);
      backend.endSession();
      await tester.pumpAndSettle();
      expect(find.text('Sesimu habis'), findsOneWidget);
    });

    testWidgets('promises no account or reminder the app cannot give', (
      tester,
    ) async {
      await open(
        tester,
        '/settings',
        signedIn: false,
        available: false,
        reminders: false,
      );
      expect(find.text('Nama pengguna'), findsOneWidget);
      expect(find.text('Target 1 pelajaran'), findsOneWidget);
    });

    for (final (row, inside) in [
      ('Akun', 'Nama pengguna'),
      ('Belajar', 'Target harian'),
      ('Tampilan', 'Tema aplikasi'),
    ]) {
      testWidgets('$row opens, and both ways back return', (tester) async {
        await open(tester, '/settings');
        for (final back in [
          () => tester.tap(find.byTooltip('Kembali')),
          () => tester.binding.handlePopRoute(),
        ]) {
          await tester.tap(find.text(row));
          await tester.pumpAndSettle();
          expect(find.text(inside), findsOneWidget);
          expect(find.byType(NavigationBar), findsNothing);
          await back();
          await tester.pumpAndSettle();
          expect(find.byType(SettingsScreen), findsOneWidget);
          expect(find.text(inside), findsNothing);
        }
      });
    }

    testWidgets('a category opened by address still leads back', (
      tester,
    ) async {
      await open(tester, '/settings/display');
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });

  testWidgets('the app theme can be chosen, and outlives the account', (
    tester,
  ) async {
    await open(tester, '/settings/display');
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(theme.value, ThemeMode.dark);
    await account.signOut();
    expect((await AppTheme.load()).value, ThemeMode.dark);
    await tester.tap(find.text('Ikut HP'));
    await tester.pumpAndSettle();
    expect(theme.value, ThemeMode.system);
  });

  for (final url in [
    '/settings',
    '/settings/account',
    '/settings/password',
    '/settings/learning',
    '/settings/display',
  ]) {
    testWidgets('$url fits a small screen with large text', (tester) async {
      await open(tester, url, size: const Size(320, 480), textScale: 1.5);
      await progress.setReminder(19 * 60);
      await progress.claim('html-basics');
      await finishOffline(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a guest can go and sign in', (tester) async {
    await open(tester, '/settings/account', signedIn: false);
    expect(find.text('Keluar'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('shows the account and that all is saved', (tester) async {
    await open(tester, '/settings/account');
    expect(find.text('nama@example.com'), findsOneWidget);
    expect(find.text('Semua progres tersimpan'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsNothing);
  });

  testWidgets('shows how much is waiting, until it is sent', (tester) async {
    await open(tester, '/settings/account');
    await finishOffline(tester);
    expect(find.textContaining('1 pelajaran belum terkirim'), findsOneWidget);

    backend.failWith = null;
    await account.sync();
    await tester.pump();
    expect(find.text('Semua progres tersimpan'), findsOneWidget);
  });

  testWidgets('says so when the account could not be read', (tester) async {
    await open(tester, '/settings/account');
    backend.failWith = BackendError.offline;
    await account.sync();
    await tester.pump();
    expect(find.text('Semua progres tersimpan'), findsNothing);
    expect(find.textContaining('Belum tersambung'), findsOneWidget);
  });

  testWidgets('an ended session asks to sign in again', (tester) async {
    await open(tester, '/settings/account');
    backend.endSession();
    await tester.pumpAndSettle();
    expect(find.text('Sesimu habis'), findsOneWidget);
    await tester.tap(find.text('Masuk lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('Keluar asks first, then signs out', (tester) async {
    await open(tester, '/settings/account');
    await progress.markDone('a/01-one');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keluar'));
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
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
    await open(tester, '/settings/account');
    await finishOffline(tester);
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isTrue);
    expect(progress.done, {'a/01-one'});

    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tetap keluar'));
    await tester.pumpAndSettle();
    expect(account.signedIn, isFalse);
    expect(progress.done, isEmpty);
  });

  testWidgets('without an account server only the name is left', (
    tester,
  ) async {
    await open(tester, '/settings/account', signedIn: false, available: false);
    expect(find.text('Nama pengguna'), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('Akun runs from the name to the red way out', (tester) async {
    await open(tester, '/settings/account');
    final order = [
      for (final t in [
        'Nama pengguna',
        'nama@example.com',
        'Ganti email',
        'Verifikasi dua langkah (2FA)',
        'Nomor HP',
        'Keluar',
      ])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(order, [...order]..sort());
    Color? fill(String label) {
      final box = find.descendant(
        of: find.widgetWithText(FilledButton, label),
        matching: find.byType(DecoratedBox),
      );
      return (tester.widget<DecoratedBox>(box.first).decoration
              as BoxDecoration)
          .color;
    }

    expect(fill('Keluar'), Palette.light.danger);
    expect(fill('Ganti email'), Palette.light.action);
  });

  Future<void> typePassword(
    WidgetTester tester,
    String password, [
    String? again,
  ]) async {
    await tester.enterText(find.byKey(const ValueKey('password')), password);
    await tester.enterText(
      find.byKey(const ValueKey('again')),
      again ?? password,
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    await tester.enterText(find.byKey(const ValueKey('code')), code);
    await tester.tap(find.text('Simpan password'));
    await tester.pumpAndSettle();
  }

  testWidgets('a password is typed twice and confirmed with an email code', (
    tester,
  ) async {
    await open(tester, '/settings/account');
    await tester.tap(find.text('Atur password'));
    await tester.pumpAndSettle();
    await typePassword(tester, '1234567');
    expect(find.text('Passwordnya minimal 8 karakter'), findsOneWidget);
    await typePassword(tester, 'é' * 37);
    expect(find.text('Passwordnya kepanjangan'), findsOneWidget);
    await typePassword(tester, ' kopi susu ', 'kopi susu');
    expect(find.text('Kedua password belum sama'), findsOneWidget);
    expect(backend.codesSentTo, isEmpty);

    await typePassword(tester, ' kopi susu ');
    expect(backend.codesSentTo, ['nama@example.com']);
    await typeCode(tester, '654321');
    expect(find.textContaining('Kodenya salah'), findsOneWidget);
    expect(backend.passwords, isEmpty);

    await typeCode(tester, '123456');
    expect(backend.passwords, {'nama@example.com': ' kopi susu '});
    await tester.tap(find.text('Balik ke Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Atur password'), findsNothing);
    expect(find.text('Ganti password'), findsOneWidget);
  });

  testWidgets('a password refused after the code needs no second code', (
    tester,
  ) async {
    await open(tester, '/settings/password');
    await typePassword(tester, '12345678');
    await typeCode(tester, '123456');
    expect(find.textContaining('gampang ditebak'), findsOneWidget);
    await typePassword(tester, 'kopi susu');
    expect(backend.passwords, {'nama@example.com': 'kopi susu'});
    expect(backend.codesSentTo, hasLength(1));
  });

  testWidgets('a guest cannot open the password page', (tester) async {
    await open(tester, '/settings/password', signedIn: false);
    expect(find.text('Belum masuk'), findsOneWidget);
  });

  testWidgets('the daily goal can be changed and reaches the account', (
    tester,
  ) async {
    await open(tester, '/settings/learning');
    expect(find.textContaining('Pelindung streak: 0 dari 2'), findsOneWidget);
    final three = find.bySemanticsLabel('3 pelajaran');
    expect(tester.getSize(three).height, greaterThanOrEqualTo(48));
    await tester.tap(three);
    await tester.pumpAndSettle();
    expect(progress.goal, 3);
    expect(backend.goals['nama'], 3);
    final pill = tester.getRect(find.byKey(const ValueKey('pill')));
    expect(pill.center.dx, closeTo(tester.getCenter(three).dx, 1));
  });

  testWidgets('a guest without a server can set the goal too', (tester) async {
    await open(tester, '/settings/learning', signedIn: false, available: false);
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(progress.goal, 5);
  });

  testWidgets('a name is saved, greets in Beranda and can be removed', (
    tester,
  ) async {
    await open(tester, '/settings/account');
    // The name comes first on the page.
    FilledButton save() => tester.widget(find.byType(FilledButton).first);
    expect(save().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  Rani ');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect((progress.name, backend.names['nama']), ('Rani', 'Rani'));
    expect(find.text('Tersimpan'), findsOneWidget);
    expect(save().onPressed, isNull);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(navTab('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Rani'), findsOneWidget);
    await tester.tap(navTab('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((progress.name, backend.names['nama']), ('', ''));
  });

  testWidgets('a synced name shows, but not over what is being typed', (
    tester,
  ) async {
    await open(tester, '/settings/account');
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

  testWidgets('a switch row does not shrink when pressed', (tester) async {
    await open(tester, '/settings/learning');
    expect(
      find.ancestor(
        of: find.byType(SwitchListTile),
        matching: find.byType(Pressable),
      ),
      findsNothing,
    );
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
    await open(tester, '/settings/learning');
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
    await open(tester, '/settings/learning');
    phone.allowed = false;
    await turnOn(tester);
    expect(find.text('Pilih jam'), findsNothing);
    expect(find.textContaining('belum diizinkan'), findsOneWidget);
    expect(progress.reminder, isNull);
  });

  testWidgets('says so when notifications were turned off later', (
    tester,
  ) async {
    await open(tester, '/settings/learning');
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
    await open(tester, '/settings/learning', reminders: false);
    expect(find.text('Pengingat harian'), findsNothing);
  });

  testWidgets('the time picker fits a small screen with large text', (
    tester,
  ) async {
    await open(
      tester,
      '/settings/learning',
      size: const Size(320, 568),
      textScale: 1.6,
    );
    await turnOn(tester);
    expect(find.text('Pilih jam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await open(
      tester,
      '/settings/account',
      size: const Size(320, 480),
      textScale: 1.5,
    );
    await finishOffline(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();
    expect(find.text('Tetap keluar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
