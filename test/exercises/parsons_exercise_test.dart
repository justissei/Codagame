import 'dart:math';

import 'package:codagame/exercises/parsons_exercise.dart';
import 'package:codagame/logic/content.dart';
import 'package:codagame/theme/app_theme.dart';
import 'package:codagame/theme/palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const step = ParsonsStep(
  id: 'p',
  prompt: 'Susun?',
  hints: ['h'],
  lines: [
    ParsonsLine('a', '<p>'),
    ParsonsLine('b', 'Halo'),
    ParsonsLine('c', '</p>'),
    ParsonsLine('d', '<h1>'),
  ],
  solutions: [
    ['a', 'b', 'c'],
  ],
);

Future<List<List<String>?>> pump(
  WidgetTester tester, {
  ParsonsStep s = step,
  bool locked = false,
  int seed = 1,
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
              ParsonsExercise(
                step: s,
                locked: locked,
                onChanged: calls.add,
                random: Random(seed),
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
  testWidgets('tap builds the answer in order', (tester) async {
    final calls = await pump(tester);
    await tester.tap(find.text('<p>'));
    await tester.pump();
    await tester.tap(find.text('Halo'));
    await tester.pump();
    expect(calls.last, ['a', 'b']);
    // The number sits apart from the code, so wrapped code stays indented.
    expect(find.text('<p>'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
      findsOneWidget,
    );
  });

  testWidgets('tap returns a line to the pool', (tester) async {
    final calls = await pump(tester);
    await tester.tap(find.text('<p>'));
    await tester.pump();
    await tester.tap(find.text('Halo'));
    await tester.pump();
    await tester.tap(
      find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
    );
    await tester.pump();
    expect(calls.last, ['b']);
    await tester.tap(
      find.bySemanticsLabel('Baris 1: Halo, ketuk untuk mengembalikan'),
    );
    await tester.pump();
    expect(calls.last, isNull);
    expect(find.text('Ketuk baris di bawah untuk menyusun'), findsOneWidget);
  });

  testWidgets('starts on an unsolved order', (tester) async {
    const two = ParsonsStep(
      id: 'p',
      prompt: 'Susun?',
      hints: ['h'],
      lines: [ParsonsLine('a', 'satu'), ParsonsLine('b', 'dua')],
      solutions: [
        ['a', 'b'],
      ],
    );
    for (var seed = 0; seed < 20; seed++) {
      await pump(tester, s: two, seed: seed);
      final satu = tester.getTopLeft(find.text('satu')).dx;
      final dua = tester.getTopLeft(find.text('dua')).dx;
      expect(dua < satu, isTrue, reason: 'seed $seed');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a distractor does not hide a solved start', (tester) async {
    const withExtra = ParsonsStep(
      id: 'p',
      prompt: 'Susun?',
      hints: ['h'],
      lines: [
        ParsonsLine('a', 'satu'),
        ParsonsLine('b', 'dua'),
        ParsonsLine('x', 'lebih'),
      ],
      solutions: [
        ['a', 'b'],
      ],
    );
    for (var seed = 0; seed < 20; seed++) {
      await pump(tester, s: withExtra, seed: seed);
      final satu = tester.getTopLeft(find.text('satu'));
      final dua = tester.getTopLeft(find.text('dua'));
      final duaFirst =
          dua.dy < satu.dy || (dua.dy == satu.dy && dua.dx < satu.dx);
      expect(duaFirst, isTrue, reason: 'seed $seed');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('locked ignores taps', (tester) async {
    final calls = await pump(tester, locked: true);
    await tester.tap(find.text('<p>'));
    await tester.pump();
    expect(calls, isEmpty);
  });

  testWidgets('no overflow at 320 wide, text scale 2', (tester) async {
    const long = ParsonsStep(
      id: 'p',
      prompt: 'Susun?',
      hints: ['h'],
      lines: [
        ParsonsLine(
          'a',
          '<p>Ini kalimat yang cukup panjang untuk satu baris.</p>',
        ),
        ParsonsLine('b', 'Halo'),
      ],
      solutions: [
        ['a', 'b'],
      ],
    );
    await pump(tester, s: long, size: const Size(320, 640), textScale: 2);
    await tester.tap(find.textContaining('Ini kalimat'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
