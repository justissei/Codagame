import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/widgets/study_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

void main() {
  late ProgressStore progress;
  late FakeBackend backend;
  late AccountSync account;

  /// Signed in with [coins], unless it is null.
  Future<void> open(
    WidgetTester tester, {
    int? coins,
    String url = '/rewards?part=shop',
    Set<String> done = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
  }) async {
    progress = await testStore(done);
    backend = FakeBackend(userId: coins == null ? null : 'A');
    account = AccountSync(progress, backend: backend, xpOf: (_) => 10);
    addTearDown(account.dispose);
    if (coins != null) {
      backend.coins['A'] = {('goal', '2026-01-01'): coins};
      await progress.adopt('A');
      await account.sync();
    }
    await pumpApp(
      tester,
      url,
      course: rewardCourse(),
      progress: progress,
      account: account,
      size: size,
      textScale: textScale,
      mode: mode,
    );
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Koleksi opens on Hadiah and switches to Toko', (tester) async {
    await open(tester, coins: 85, url: '/rewards');
    expect(find.text('Koleksi'), findsWidgets);
    expect(find.text('85'), findsOneWidget);
    expect(find.byType(StudyCalendar), findsOneWidget);
    await tester.tap(find.text('Toko'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyCalendar), findsNothing);
    for (final kind in ['Stiker', 'Tema editor', 'Bingkai foto']) {
      expect(find.text(kind), findsOneWidget);
    }
    await tester.tap(find.text('Hadiah'));
    await tester.pumpAndSettle();
    expect(find.byType(StudyCalendar), findsOneWidget);
  });

  testWidgets('Hadiah and Toko slide past each other', (tester) async {
    await open(tester, coins: 85, url: '/rewards');
    double left(String text) => tester.getTopLeft(find.text(text)).dx;
    final toko = left('Toko');
    await tester.tap(find.text('Toko'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(left('Riak'), greaterThan(60), reason: 'comes from the right');
    expect(find.byType(StudyCalendar), findsOneWidget, reason: 'still leaving');
    expect(left('Toko'), toko, reason: 'the switch stays');
    await tester.pumpAndSettle();
    expect(left('Riak'), lessThan(60));
  });

  testWidgets('keping count up slowly enough to follow', (tester) async {
    await open(tester, coins: 85, url: '/');
    await tester.tap(navTab('Koleksi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('85'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('85'), findsOneWidget);
  });

  testWidgets('numbers count again on every visit', (tester) async {
    await open(tester, coins: 85, url: '/rewards');
    Future<void> counts(Finder tab) async {
      expect(find.text('85'), findsOneWidget);
      await tester.tap(tab);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('85'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('85'), findsOneWidget);
    }

    await counts(find.text('Toko'));
    await counts(find.text('Hadiah'));
    await tester.tap(navTab('Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(navTab('Koleksi'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('85'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('85'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the fill of the switch fits its outline, text x$scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, coins: 85, url: '/rewards');
      final fill = tester.getRect(
        find
            .descendant(
              of: find.byType(FractionallySizedBox),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        tester.getSize(find.byType(SegmentedButton<bool>)).height,
        greaterThanOrEqualTo(48),
        reason: 'the tap area',
      );
      // The outline has no widget of its own, so look at what is drawn.
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final ratio = tester.view.devicePixelRatio;
      late final int Function(double y) pixel;
      await tester.runAsync(() async {
        final image = await layer.toImage(
          Offset.zero & tester.view.physicalSize,
        );
        final bytes = (await image.toByteData())!;
        pixel = (y) => bytes.getUint32(
          ((y * ratio).floor() * image.width +
                  ((fill.left + 20) * ratio).floor()) *
              4,
        );
      });
      final inside = pixel(fill.top + 4);
      expect(pixel(fill.top + 0.4), isNot(inside), reason: 'the outline');
      expect(pixel(fill.top + 2), inside, reason: 'only one line');
      expect(pixel(fill.bottom - 0.6), isNot(inside), reason: 'the outline');
    });
  }

  testWidgets('without an account server there is no shop', (tester) async {
    await pumpApp(tester, '/rewards?part=shop', course: rewardCourse());
    expect(find.text('Toko'), findsNothing);
    expect(find.byType(StudyCalendar), findsOneWidget);
  });

  testWidgets('a guest sees the shop and is led to sign in', (tester) async {
    await open(tester);
    expect(find.text('Riak'), findsOneWidget);
    await tapOn(tester, find.text('Riak'));
    expect(find.textContaining('Beli,'), findsNothing);
    await tapOn(tester, find.text('Masuk biar dapat keping').last);
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('buying a sticker, then wearing it and taking it off', (
    tester,
  ) async {
    await open(tester, coins: 85);
    await tapOn(tester, find.text('Riak'));
    expect(
      find.text('Sisa kepingmu nanti 35. Pembelian nggak bisa dibatalkan.'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Beli, 50 keping'));
    expect(progress.coins, 35);
    expect(progress.photo, isNull);
    await tapOn(tester, find.text('Pakai'));
    expect(progress.photo, 'riak');
    expect(find.text('Sedang kamu pakai.'), findsOneWidget);
    await tapOn(tester, find.text('Lepas'));
    expect(progress.photo, isNull);
    await tapOn(tester, find.byTooltip('Tutup'));
    expect(find.text('Punyamu'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
  });

  testWidgets('a bought theme joins the list in Tampilan', (tester) async {
    await open(tester, coins: 200);
    await tapOn(tester, find.text('Senja'));
    await tapOn(tester, find.text('Beli, 150 keping'));
    await tapOn(tester, find.text('Pakai'));
    expect(progress.editorTheme, 'theme-senja');
    await tester.pumpWidget(const SizedBox());
    await pumpApp(
      tester,
      '/settings/display',
      progress: progress,
      account: account,
    );
    expect(find.text('Senja'), findsOneWidget);
    expect(find.text('Laut'), findsNothing);
  });

  testWidgets('too few keping says how many are missing', (tester) async {
    await open(tester, coins: 85);
    await tapOn(tester, find.text('Garis'));
    expect(find.text('Harganya 100 keping. Kurang 15 keping.'), findsOneWidget);
    expect(find.textContaining('Beli,'), findsNothing);
    // The panel covers the menu, so a tap there only closes the panel.
    expect(navTab('Beranda').hitTestable(), findsNothing);
  });

  testWidgets('offline it says so, and nothing is spent', (tester) async {
    await open(tester, coins: 85);
    backend.failWith = BackendError.offline;
    await tapOn(tester, find.text('Riak'));
    await tapOn(tester, find.text('Beli, 50 keping'));
    expect(find.textContaining('Belanja butuh internet'), findsOneWidget);
    expect(progress.coins, 85);
    backend.failWith = null;
    await tapOn(tester, find.text('Beli, 50 keping'));
    expect(progress.coins, 35);
  });

  testWidgets('keping spent on another phone leave too few here', (
    tester,
  ) async {
    await open(tester, coins: 85);
    backend.coins['A']![('purchase', 'sticker-daun')] = -75;
    await tapOn(tester, find.text('Riak'));
    await tapOn(tester, find.text('Beli, 50 keping'));
    expect(find.text('Kepingmu di akun nggak cukup.'), findsOneWidget);
    expect(progress.coins, 10);
    expect(find.text('Harganya 50 keping. Kurang 40 keping.'), findsOneWidget);
  });

  testWidgets('a second tap while buying does nothing', (tester) async {
    await open(tester, coins: 85);
    backend.holdBuy = Completer();
    await tapOn(tester, find.text('Riak'));
    await tapOn(tester, find.text('Beli, 50 keping'));
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Membeli...'),
    );
    expect(button.onPressed, isNull);
    // Closing the panel does not lose the purchase.
    await tapOn(tester, find.byTooltip('Tutup'));
    backend.holdBuy!.complete();
    await tester.pumpAndSettle();
    expect(progress.owns('sticker-riak'), isTrue);
  });

  testWidgets('an ended session asks to sign in again', (tester) async {
    await open(tester, coins: 85);
    backend.endSession();
    await tapOn(tester, find.text('Riak'));
    expect(find.text('Masuk lagi buat belanja'), findsOneWidget);
    expect(find.textContaining('Beli,'), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('fits a small screen with large text, ${mode.name}', (
      tester,
    ) async {
      await open(
        tester,
        coins: 85,
        size: const Size(320, 568),
        textScale: 2,
        mode: mode,
      );
      for (final item in ['Riak', 'Laut', 'Ubin']) {
        await tapOn(tester, find.text(item).first);
        await tapOn(tester, find.byTooltip('Tutup'));
      }
      expect(tester.takeException(), isNull);
    });
  }

  group('the summary', () {
    const url = '/lesson/a/01-one/done';

    testWidgets('tells what the lesson and the goal paid', (tester) async {
      await open(tester, coins: 0, url: url);
      await progress.markDone('a/01-one');
      await tester.pumpAndSettle();
      expect(find.text('+12 keping'), findsOneWidget);
      expect(find.text('+5 keping dari target harian'), findsOneWidget);
    });

    testWidgets('says when keping come later', (tester) async {
      await open(tester, coins: 0, url: url);
      backend.failWith = BackendError.offline;
      await progress.markDone('a/01-one');
      await tester.pumpAndSettle();
      expect(find.text('Kepingnya masuk waktu kamu online.'), findsOneWidget);
    });

    testWidgets('is silent for a guest and a repeat', (tester) async {
      await open(tester, url: url, done: {'a/01-one'});
      expect(find.textContaining('eping'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await open(tester, coins: 0, url: '$url?repeat=1', done: {'a/01-one'});
      expect(find.textContaining('eping'), findsNothing);
    });
  });
}
