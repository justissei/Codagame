import 'dart:math';

import 'package:codagame/exercises/fill_blank_exercise.dart';
import 'package:codagame/logic/content.dart';
import 'package:codagame/theme/app_theme.dart';
import 'package:codagame/theme/palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const step = FillBlankStep(
  id: 'f',
  prompt: 'Isi?',
  hints: ['h'],
  template: '<___>Halo</___>',
  tokens: ['h1', 'p'],
  accepted: [
    ['h1', 'h1'],
  ],
);

Future<List<List<String>?>> pump(
  WidgetTester tester, {
  FillBlankStep s = step,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = <List<String>?>[];
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: buildTheme(Palette.light, Brightness.light),
        home: Scaffold(
          body: ListView(
            children: [
              FillBlankExercise(
                step: s,
                locked: false,
                onChanged: calls.add,
                random: Random(1),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return calls;
}

void main() {
  testWidgets('one token fills two blanks', (tester) async {
    final calls = await pump(tester);
    expect(find.bySemanticsLabel('Kotak 1 kosong'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('h1, ketuk untuk mengisi'));
    await tester.pump();
    expect(calls.last, isNull);
    await tester.tap(find.bySemanticsLabel('h1, ketuk untuk mengisi'));
    await tester.pump();
    expect(calls.last, ['h1', 'h1']);
  });

  testWidgets('tapping a filled blank empties it', (tester) async {
    final calls = await pump(tester);
    final h1 = find.bySemanticsLabel('h1, ketuk untuk mengisi');
    await tester.tap(h1);
    await tester.pump();
    await tester.tap(h1);
    await tester.pump();
    await tester.tap(
      find.bySemanticsLabel('Kotak 1: h1, ketuk untuk mengosongkan'),
    );
    await tester.pump();
    expect(calls.last, isNull);
    await tester.tap(find.bySemanticsLabel('p, ketuk untuk mengisi'));
    await tester.pump();
    expect(calls.last, ['p', 'h1']);
  });

  testWidgets('no overflow at 320 wide, text scale 2', (tester) async {
    const long = FillBlankStep(
      id: 'f',
      prompt: 'Isi?',
      hints: ['h'],
      template: '<___>Ini kalimat yang cukup panjang untuk satu baris.</___>',
      tokens: ['p', 'h1'],
      accepted: [
        ['p', 'p'],
      ],
    );
    await pump(tester, s: long, size: const Size(320, 640), textScale: 2);
    await tester.tap(find.bySemanticsLabel('p, ketuk untuk mengisi'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('long line wraps so every blank stays on screen', (tester) async {
    const long = FillBlankStep(
      id: 'f',
      prompt: 'Isi?',
      hints: ['h'],
      template: '<___>Aku suka belajar HTML.</___>',
      tokens: ['p', 'h1'],
      accepted: [
        ['p', 'p'],
      ],
    );
    await pump(tester, s: long, size: const Size(320, 640));
    for (final label in ['Kotak 1 kosong', 'Kotak 2 kosong']) {
      final rect = tester.getRect(find.bySemanticsLabel(label));
      expect(rect.right, lessThanOrEqualTo(320), reason: label);
    }
  });
}
