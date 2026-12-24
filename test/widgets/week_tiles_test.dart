import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/week_tiles.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    // The test font gives every letter the same width, which hides the bug.
    final font = FontLoader('LexendForWeek');
    for (final weight in ['Regular', 'SemiBold']) {
      final bytes = File('assets/fonts/Lexend-$weight.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
  });

  testWidgets('the day names keep one size in narrow tiles and large text', (
    tester,
  ) async {
    final theme = buildTheme(Palette.light, Brightness.light);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'LexendForWeek'),
        ),
        builder: (context, child) =>
            MediaQuery.withClampedTextScaling(minScaleFactor: 2, child: child!),
        home: Center(
          child: SizedBox(
            width: 248,
            child: WeekTiles(week: List.filled(7, null), today: 3),
          ),
        ),
      ),
    );
    final names = [
      for (final day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
        tester.renderObject<RenderParagraph>(find.text(day)),
    ];
    expect({
      for (final name in names) name.localToGlobal(Offset.zero).dy,
    }, hasLength(1));
    expect({
      for (final name in names)
        MatrixUtils.transformRect(
          name.getTransformTo(null),
          Offset.zero & name.size,
        ).height.toStringAsFixed(1),
    }, hasLength(1));
    // Nothing is cut off: each name fits the 32 px of its tile.
    for (final name in names) {
      expect(name.getMaxIntrinsicWidth(double.infinity), lessThan(32));
    }
  });
}
