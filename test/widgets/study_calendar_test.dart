import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixtures.dart';

void main() {
  /// Lessons on 30 December, 1 January (two) and 2 January; today is the 3rd.
  Future<ProgressStore> studied() async {
    var now = DateTime(2025, 12, 30, 9);
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load(now: () => now);
    await store.markDone('a/01-one');
    now = DateTime(2026, 1, 1, 9);
    await store.markDone('a/01-one');
    await store.markDone('a/02-two');
    now = DateTime(2026, 1, 2, 9);
    await store.markDone('old/lesson');
    now = DateTime(2026, 1, 3, 9);
    return store;
  }

  Future<void> tapDay(WidgetTester tester, String label) async {
    final day = find.bySemanticsLabel(label);
    await tester.ensureVisible(day);
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pumpAndSettle();
  }

  Future<void> tapTip(WidgetTester tester, String tip) async {
    await tester.ensureVisible(find.byTooltip(tip));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tip));
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String tip) =>
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip(tip),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed !=
      null;

  const size = Size(390, 1600);

  testWidgets('a day with lessons lists them, once more hides them', (
    tester,
  ) async {
    await pumpApp(tester, '/profile', progress: await studied(), size: size);
    expect(find.text('Januari 2026'), findsOneWidget);
    expect(find.textContaining('Ketuk tanggal berwarna'), findsOneWidget);

    await tapDay(tester, '1 Januari, 2 pelajaran');
    expect(find.text('Kamis, 1 Januari'), findsOneWidget);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Pelajaran dua'), findsOneWidget);

    await tapDay(tester, '1 Januari, 2 pelajaran');
    expect(find.text('Pelajaran satu'), findsNothing);
  });

  testWidgets('a day without lessons is no button and says nothing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, '/profile', progress: await studied(), size: size);
    expect(
      tester.getSemantics(find.bySemanticsLabel('3 Januari, hari ini')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('2 Januari, 1 pelajaran')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('a lesson the app no longer has is still counted', (
    tester,
  ) async {
    await pumpApp(tester, '/profile', progress: await studied(), size: size);
    await tapDay(tester, '2 Januari, 1 pelajaran');
    expect(find.textContaining('tidak ada di versi ini'), findsOneWidget);
  });

  testWidgets('goes back to the first month with lessons, not past today', (
    tester,
  ) async {
    await pumpApp(tester, '/profile', progress: await studied(), size: size);
    expect(enabled(tester, 'Bulan berikutnya'), isFalse);
    await tapTip(tester, 'Bulan sebelumnya');
    expect(find.text('Desember 2025'), findsOneWidget);
    expect(find.bySemanticsLabel('31 Desember'), findsOneWidget);
    expect(find.bySemanticsLabel('30 Desember, 1 pelajaran'), findsOneWidget);
    expect(enabled(tester, 'Bulan sebelumnya'), isFalse);
    await tapTip(tester, 'Bulan berikutnya');
    expect(find.text('Januari 2026'), findsOneWidget);
  });

  testWidgets('the 1st sits under its weekday, and days are big enough', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/profile',
      progress: await studied(),
      size: const Size(360, 1600),
    );
    final first = tester.getRect(
      find.bySemanticsLabel('1 Januari, 2 pelajaran'),
    );
    expect(first.width, greaterThanOrEqualTo(44));
    expect(first.height, 48);
    expect(
      tester.getCenter(find.text('Kam')).dx,
      moreOrLessEquals(first.center.dx, epsilon: 1),
    );
  });

  testWidgets('fits a small screen with large text in dark mode', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/profile',
      progress: await studied(),
      size: const Size(320, 1600),
      textScale: 2,
      mode: ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('without any lesson it says what will show up', (tester) async {
    await pumpApp(tester, '/profile', size: size);
    expect(find.textContaining('akan berwarna di sini'), findsOneWidget);
  });

  testWidgets('an open day in an older month closes when progress is cleared', (
    tester,
  ) async {
    final store = await studied();
    await pumpApp(tester, '/profile', progress: store, size: size);
    await tapTip(tester, 'Bulan sebelumnya');
    await tapDay(tester, '30 Desember, 1 pelajaran');
    await store.clear();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Pelajaran satu'), findsNothing);
    expect(find.text('Januari 2026'), findsOneWidget);
    expect(find.textContaining('akan berwarna di sini'), findsOneWidget);
  });
}
