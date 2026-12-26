import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/settings_account_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

void main() {
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  double scale(WidgetTester tester) => tester
      .widget<Transform>(find.byKey(const ValueKey('grow')))
      .transform
      .entry(0, 0);

  /// Whether the app asked Android to close it.
  List<String> systemCalls(WidgetTester tester) {
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  testWidgets('a lesson says what is lost, and staying keeps the step', (
    tester,
  ) async {
    await pumpApp(tester, '/lesson/a/01-one');
    await tap(tester, 'Lanjut');
    for (final ask in [
      () => tester.tap(find.byTooltip('Tutup')),
      () => tester.binding.handlePopRoute(),
    ]) {
      await ask();
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari pelajaran ini?'), findsOneWidget);
      expect(find.textContaining('langkah 2 dari 2'), findsOneWidget);
      expect(find.textContaining('mulai dari awal'), findsOneWidget);
      expect(find.textContaining('baru kamu dapat'), findsOneWidget);
      await tap(tester, 'Lanjut belajar');
      expect(find.text('Pilih yang benar?'), findsOneWidget);
    }
  });

  testWidgets('a repeated lesson keeps its XP', (tester) async {
    await pumpApp(
      tester,
      '/lesson/a/01-one',
      progress: await testStore({'a/01-one'}),
    );
    await back(tester);
    expect(find.textContaining('sudah kamu dapat tetap ada'), findsOneWidget);
  });

  testWidgets('a mini project keeps its code', (tester) async {
    FakeSandbox.install();
    await pumpApp(
      tester,
      '/lesson/a/project',
      course: projectCourse(),
      progress: await testStore({'a/01-one'}),
    );
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari proyek ini?'), findsOneWidget);
    expect(find.textContaining('Kodemu tersimpan'), findsOneWidget);
    await tap(tester, 'Keluar');
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('the question pops in, at once under reduce-motion', (
    tester,
  ) async {
    for (final reduceMotion in [false, true]) {
      await pumpApp(
        tester,
        '/lesson/a/01-one',
        progress: await testStore(),
        reduceMotion: reduceMotion,
      );
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pump();
      expect(scale(tester), reduceMotion ? 1 : lessThan(0.9));
      await tester.pumpAndSettle();
      expect(scale(tester), 1);
      await tap(tester, 'Lanjut belajar');
    }
  });

  group('leaving the app', () {
    testWidgets('without a streak only names the goal', (tester) async {
      final calls = systemCalls(tester);
      await pumpApp(tester, '/');
      await back(tester);
      expect(find.text('Keluar dari Kodelima?'), findsOneWidget);
      expect(
        find.text(
          'Target hari ini baru 0 dari 1 pelajaran. Progresmu tetap tersimpan.',
        ),
        findsOneWidget,
      );
      await tap(tester, 'Lanjut belajar');
      expect(calls, isNot(contains('SystemNavigator.pop')));

      await back(tester);
      await tap(tester, 'Keluar');
      expect(calls, contains('SystemNavigator.pop'));
    });

    for (final (days, message) in [
      (1, 'streak 1 harimu mulai lagi dari nol'),
      (7, 'satu pelindung terpakai untuk menjaga streak 7 harimu'),
    ]) {
      testWidgets('after $days days names what the streak does', (
        tester,
      ) async {
        var now = DateTime(2026);
        SharedPreferences.setMockInitialValues({});
        final store = await ProgressStore.load(now: () => now);
        for (var day = 1; day <= days; day++) {
          now = DateTime(2026, 1, day, 8);
          store.refreshDay();
          await store.markDone('a/01-one');
        }
        now = DateTime(2026, 1, days + 1, 8);
        store.refreshDay();
        await pumpApp(tester, '/', progress: store);
        await back(tester);
        expect(find.textContaining(message), findsOneWidget);
      });
    }

    testWidgets('asks nothing once the goal is met', (tester) async {
      final store = await testStore();
      await store.markDone('a/01-one');
      await pumpApp(tester, '/', progress: store);
      await back(tester);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('forms', () {
    Future<void> open(WidgetTester tester, String url, {String? user}) async {
      final store = await testStore();
      if (user != null) await store.adopt(user);
      await pumpApp(
        tester,
        url,
        progress: store,
        account: AccountSync(
          store,
          backend: FakeBackend(userId: user),
          xpOf: (_) => 10,
        ),
      );
    }

    testWidgets('a typed password asks, an empty one does not', (tester) async {
      await open(tester, '/settings/account', user: 'nama');
      await tap(tester, 'Atur password');
      await back(tester);
      expect(find.byType(AccountSettingsScreen), findsOneWidget);

      await tap(tester, 'Atur password');
      await tester.enterText(find.byType(TextField).first, 'rahasia-baru');
      await tester.pump();
      await back(tester);
      expect(find.text('Keluar tanpa menyimpan?'), findsOneWidget);
      await tap(tester, 'Batal');
      expect(find.text('rahasia-baru'), findsOneWidget);
      await back(tester);
      await tap(tester, 'Keluar');
      expect(find.byType(AccountSettingsScreen), findsOneWidget);
    });

    testWidgets('a half-done email change asks', (tester) async {
      await open(tester, '/settings/email', user: 'nama');
      await tester.enterText(find.byType(TextField), 'baru@example.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Kirim kode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Keluar dari ganti email?'), findsOneWidget);
      expect(find.textContaining('masih nama@example.com'), findsOneWidget);
      await tap(tester, 'Keluar');
      expect(find.byType(AccountSettingsScreen), findsOneWidget);
    });

    testWidgets('signing in asks once the code is sent', (tester) async {
      await open(tester, '/auth');
      await tester.enterText(find.byType(TextField), 'baru@example.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Kirim kode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Keluar sebelum masuk?'), findsOneWidget);
      await tap(tester, 'Keluar');
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('an unsent report note asks', (tester) async {
      await open(tester, '/lesson/a/01-one');
      await tap(tester, 'Lanjut');
      await tap(tester, 'Lapor');
      await tester.enterText(find.byType(TextField), 'Soalnya aneh');
      await tester.pump();
      await back(tester);
      expect(find.text('Buang laporan ini?'), findsOneWidget);
      await tap(tester, 'Batal');
      expect(find.text('Soalnya aneh'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup').last);
      await tester.pumpAndSettle();
      await tap(tester, 'Buang');
      expect(find.text('Soalnya aneh'), findsNothing);
      expect(find.text('Pilih yang benar?'), findsOneWidget);
    });
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await pumpApp(
      tester,
      '/lesson/a/01-one',
      size: const Size(320, 480),
      textScale: 2,
    );
    await back(tester);
    expect(tester.takeException(), isNull);
    await tap(tester, 'Keluar');
    expect(find.byType(AlertDialog), findsNothing);
  });
}
