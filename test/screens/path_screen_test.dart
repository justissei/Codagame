import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/widgets/tile_floor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

const _firstChapter = {'a/01-one', 'a/02-two', 'a/03-three'};

List<TileState> _tiles(WidgetTester tester) => [
  for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (paint.painter case final TilePainter t) t.state,
];

void main() {
  testWidgets('lists every chapter, lesson and mini project', (tester) async {
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Pelajaran tiga'), findsOneWidget);
    expect(find.text('Selesai · 3 menit'), findsOneWidget);
    expect(find.text('3 menit'), findsNWidgets(2));
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('Mini proyek: Proyek'), findsNWidgets(2));
    expect(_tiles(tester), [
      TileState.finished,
      TileState.next,
      TileState.empty,
      TileState.empty,
      TileState.empty,
    ]);
  });

  testWidgets('a lesson done out of order leaves the first gap as next', (
    tester,
  ) async {
    await pumpApp(tester, '/path', progress: await testStore({'a/02-two'}));
    expect(_tiles(tester).take(3), [
      TileState.next,
      TileState.finished,
      TileState.empty,
    ]);
  });

  testWidgets('a later lesson opens, and closing returns to Jalur', (
    tester,
  ) async {
    await pumpApp(tester, '/path');
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(find.text('Penjelasan singkat.'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Peta jalur'), findsOneWidget);
  });

  testWidgets('repeating a lesson does not promise XP again', (tester) async {
    await pumpApp(tester, '/path');
    for (final repeat in [false, true]) {
      await tester.tap(find.text('Pelajaran satu'));
      await tester.pumpAndSettle();
      if (repeat) {
        await tester.tap(find.text('Pelajari ulang'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Benar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cek jawaban'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('+10 XP'), repeat ? findsNothing : findsOneWidget);
      expect(
        find.text('Pelajaran ini sudah pernah selesai, jadi XP-mu tetap.'),
        repeat ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.text('Balik ke beranda'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jalur'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('one finished lesson at a time offers to repeat', (tester) async {
    await pumpApp(
      tester,
      '/path',
      progress: await testStore({'a/01-one', 'a/02-two'}),
    );
    final button = find.text('Pelajari ulang');
    expect(button, findsNothing);
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    final first = tester.getTopLeft(button).dy;
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(tester.getTopLeft(button).dy, greaterThan(first));
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
  });

  testWidgets('the repeat button scrolls into view', (tester) async {
    await pumpApp(
      tester,
      '/path',
      progress: await testStore(_firstChapter),
      size: const Size(390, 420),
    );
    await tester.tap(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(FilledButton)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  testWidgets('a guest sees which lessons need an account', (tester) async {
    final progress = await testStore(_firstChapter);
    await pumpApp(
      tester,
      '/path',
      course: testCourse(secondChapter: true),
      progress: progress,
      account: AccountSync(progress, backend: FakeBackend(), xpOf: (_) => 10),
    );
    expect(find.text('Perlu masuk'), findsOneWidget);
    await tester.tap(find.text('Bab dua, satu'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('screen readers hear one button with the lesson state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
    expect(
      tester.getSemantics(find.text('Pelajaran satu')),
      isSemantics(
        label: 'Pelajaran satu, Selesai, 3 menit',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Pelajaran dua')),
      isSemantics(label: 'Pelajaran dua, 3 menit, berikutnya'),
    );
    expect(
      tester.getSemantics(find.text('Mini proyek: Proyek').first),
      isSemantics(
        label: 'Mini proyek: Proyek, Segera hadir',
        isButton: false,
        hasTapAction: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('rows are touch sized and fit a small screen with large text', (
    tester,
  ) async {
    await pumpApp(tester, '/path');
    expect(
      tester.getSize(find.widgetWithText(InkWell, 'Pelajaran satu')).height,
      greaterThanOrEqualTo(48),
    );
    await pumpApp(
      tester,
      '/path',
      size: const Size(320, 480),
      textScale: 2,
      mode: ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
