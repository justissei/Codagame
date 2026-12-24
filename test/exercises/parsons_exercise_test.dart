import 'dart:math';

import 'package:kodelima/exercises/parsons_exercise.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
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
  bool reduceMotion = false,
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
        disableAnimations: reduceMotion,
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

/// Holds [from] past the 300 ms delay, drags to [to] and drops.
Future<void> holdAndDrag(WidgetTester t, Finder from, Offset to) async {
  final start = t.getCenter(from);
  final g = await t.startGesture(start);
  await t.pump(const Duration(milliseconds: 400));
  for (var i = 1; i <= 5; i++) {
    await g.moveTo(Offset.lerp(start, to, i / 5)!);
    await t.pump();
  }
  await g.up();
  await t.pumpAndSettle();
}

Offset upperHalf(WidgetTester t, String label) {
  final r = t.getRect(find.bySemanticsLabel(label));
  return Offset(r.center.dx, r.top + r.height / 4);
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
    expect(
      find.text('Ketuk atau tahan baris di bawah untuk menyusun'),
      findsOneWidget,
    );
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

  group('drag', () {
    Future<void> tapIn(WidgetTester t, String code) async {
      await t.tap(find.bySemanticsLabel('$code, ketuk untuk memasukkan'));
      await t.pump();
    }

    testWidgets('drag a pool line to the top of the answer', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      await holdAndDrag(
        tester,
        find.text('Halo'),
        upperHalf(tester, 'Baris 1: <p>, ketuk untuk mengembalikan'),
      );
      expect(calls.last, ['b', 'a']);
    });

    testWidgets('drag inside the answer reorders', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      await tapIn(tester, 'Halo');
      await holdAndDrag(
        tester,
        find.bySemanticsLabel('Baris 2: Halo, ketuk untuk mengembalikan'),
        upperHalf(tester, 'Baris 1: <p>, ketuk untuk mengembalikan'),
      );
      expect(calls.last, ['b', 'a']);
    });

    testWidgets('drag the only answer line back to the pool', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      await holdAndDrag(
        tester,
        find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
        tester.getCenter(find.text('Halo')),
      );
      expect(calls.last, isNull);
      expect(
        find.text('Ketuk atau tahan baris di bawah untuk menyusun'),
        findsOneWidget,
      );
    });

    testWidgets('drop outside changes nothing', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      final before = calls.length;
      await holdAndDrag(
        tester,
        find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
        const Offset(200, 800),
      );
      expect(calls.length, before);
      expect(
        find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan'),
        findsOneWidget,
      );
    });

    testWidgets('a short press does not start a drag', (tester) async {
      final calls = await pump(tester);
      final g = await tester.startGesture(tester.getCenter(find.text('Halo')));
      await tester.pump(const Duration(milliseconds: 100));
      await g.moveBy(const Offset(0, -200));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(
        find.bySemanticsLabel('Halo, ketuk untuk memasukkan'),
        findsOneWidget,
      );
    });

    testWidgets('locked lines cannot be dragged', (tester) async {
      final calls = await pump(tester, locked: true);
      await holdAndDrag(
        tester,
        find.text('Halo'),
        tester.getCenter(
          find.text('Ketuk atau tahan baris di bawah untuk menyusun'),
        ),
      );
      expect(calls, isEmpty);
    });
  });

  group('drag look', () {
    const line1 = 'Baris 1: <p>, ketuk untuk mengembalikan';

    testWidgets('indicator marks the slot while dragging', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('<p>, ketuk untuk memasukkan'));
      await tester.pump();
      final start = tester.getCenter(find.text('Halo'));
      final g = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 400));
      await g.moveTo(upperHalf(tester, line1));
      await tester.pump();
      await g.moveBy(const Offset(0, 1));
      await tester.pump();
      expect(find.byKey(const ValueKey('parsons-slot-0')), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('parsons-slot-0')), findsNothing);
    });

    testWidgets('drag feedback keeps the piece width', (tester) async {
      await pump(tester, size: const Size(320, 640), textScale: 2);
      final piece = find.bySemanticsLabel('Halo, ketuk untuk memasukkan');
      final width = tester.getSize(piece).width;
      final g = await tester.startGesture(tester.getCenter(piece));
      await tester.pump(const Duration(milliseconds: 400));
      await g.moveBy(const Offset(0, 40));
      await tester.pump();
      final feedback = find.byKey(const ValueKey('parsons-drag-feedback'));
      expect(tester.getSize(feedback).width, lessThanOrEqualTo(width + 0.5));
      expect(tester.takeException(), isNull);
      await g.up();
      await tester.pumpAndSettle();
    });

    for (final reduce in [false, true]) {
      testWidgets('the lifted line shrinks, reduced motion: $reduce', (
        tester,
      ) async {
        await pump(tester, reduceMotion: reduce);
        final piece = find.text('Halo');
        final g = await tester.startGesture(tester.getCenter(piece));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        double lifted() => tester
            .widget<Transform>(find.byKey(const ValueKey('parsons-lift')))
            .transform
            .storage[0]; // x scale
        expect(lifted(), closeTo(reduce ? 0.94 : 1, 0.001));
        await tester.pump(const Duration(milliseconds: 200));
        expect(lifted(), closeTo(0.94, 0.001));
        await g.up();
        await tester.pumpAndSettle();
      });
    }

    double scale(WidgetTester t) => t
        .widget<Transform>(find.byKey(const ValueKey('parsons-bounce')))
        .transform
        .storage[0]; // x scale

    testWidgets('bounce plays when a line lands', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('<p>, ketuk untuk memasukkan'));
      await tester.pump();
      expect(scale(tester), lessThan(1));
      await tester.pumpAndSettle();
      expect(scale(tester), closeTo(1, 0.001));
    });

    testWidgets('no bounce under reduced motion', (tester) async {
      await pump(tester, reduceMotion: true);
      await tester.tap(find.bySemanticsLabel('<p>, ketuk untuk memasukkan'));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('drop spots', () {
    Future<void> tapIn(WidgetTester t, String code) async {
      await t.tap(find.bySemanticsLabel('$code, ketuk untuk memasukkan'));
      await t.pump();
    }

    Rect line(WidgetTester t, int n, String code) => t.getRect(
      find.bySemanticsLabel('Baris $n: $code, ketuk untuk mengembalikan'),
    );

    testWidgets('a drop in the gap between lines lands there', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      await tapIn(tester, '</p>');
      final gap = Offset(
        line(tester, 1, '<p>').center.dx,
        (line(tester, 1, '<p>').bottom + line(tester, 2, '</p>').top) / 2,
      );
      await holdAndDrag(tester, find.text('Halo'), gap);
      expect(calls.last, ['a', 'b', 'c']);
    });

    testWidgets('a drop just above the first line lands first', (tester) async {
      final calls = await pump(tester);
      await tapIn(tester, '<p>');
      final top = line(tester, 1, '<p>');
      await holdAndDrag(
        tester,
        find.text('Halo'),
        Offset(top.center.dx, top.top - 4),
      );
      expect(calls.last, ['b', 'a']);
    });

    testWidgets('the lifted copy stays where it was picked up', (tester) async {
      await pump(tester, size: const Size(320, 640));
      await tapIn(tester, '<p>');
      await tester.pumpAndSettle(); // Measure after the bounce.
      final source = line(tester, 1, '<p>');
      final g = await tester.startGesture(source.center);
      await tester.pump(const Duration(milliseconds: 400));
      await g.moveBy(const Offset(0, 1));
      await tester.pump();
      final copy = tester.getRect(
        find.byKey(const ValueKey('parsons-drag-feedback')),
      );
      expect(copy.left, closeTo(source.left, 2));
      expect(copy.right, lessThanOrEqualTo(320));
      await g.up();
      await tester.pumpAndSettle();
    });
  });
}
