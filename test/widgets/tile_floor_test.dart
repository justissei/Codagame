import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/tile_floor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

List<TileState> states(int done, int total) => [
  for (var i = 0; i < total; i++) tileStateAt(i, done: done, total: total),
];

void main() {
  group('tileStateAt', () {
    test('3 of 10: finished, next, then empty', () {
      expect(states(3, 10), [
        ...List.filled(3, TileState.finished),
        TileState.next,
        ...List.filled(6, TileState.empty),
      ]);
    });
    test('0 done: first tile is next', () {
      expect(tileStateAt(0, done: 0, total: 10), TileState.next);
    });
    test('all done: every tile finished, none next', () {
      expect(states(10, 10), List.filled(10, TileState.finished));
    });
    test('done above total is clamped', () {
      expect(states(12, 10), states(10, 10));
    });
    test('negative done is clamped to 0', () {
      expect(states(-1, 10), states(0, 10));
    });
  });

  Future<void> pumpFloor(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Palette.light, Brightness.light),
      home: const Scaffold(
        body: TileFloor(label: 'HTML dasar', done: 3, total: 10),
      ),
    ),
  );

  testWidgets('floor renders total tiles', (tester) async {
    await pumpFloor(tester);
    final painters = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(TileFloor),
            matching: find.byType(CustomPaint),
          ),
        )
        .where((w) => w.painter is TilePainter);
    expect(painters.length, 10);
  });

  testWidgets('floor exposes one semantics label', (tester) async {
    await pumpFloor(tester);
    expect(
      find.bySemanticsLabel('HTML dasar, 3 dari 10 pelajaran selesai'),
      findsOneWidget,
    );
  });
}
