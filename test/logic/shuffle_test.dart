import 'dart:math';

import 'package:codagame/logic/shuffle.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shuffleUnsolved never returns a solved order', () {
    for (var seed = 0; seed < 50; seed++) {
      final r = shuffleUnsolved(
        ['a', 'b'],
        Random(seed),
        (o) => listEquals(o, ['a', 'b']),
      );
      expect(r, ['b', 'a'], reason: 'seed $seed');
    }
  });

  test('keeps every item', () {
    final r = shuffleUnsolved(
      ['a', 'b', 'c', 'd', 'e'],
      Random(3),
      (_) => false,
    );
    expect([...r]..sort(), ['a', 'b', 'c', 'd', 'e']);
  });

  test('finds the one unsolved order when most orders are solved', () {
    for (var seed = 0; seed < 50; seed++) {
      final r = shuffleUnsolved(
        ['a', 'b', 'c'],
        Random(seed),
        (o) => !listEquals(o, ['c', 'b', 'a']),
      );
      expect(r, ['c', 'b', 'a'], reason: 'seed $seed');
    }
  });

  test('keeps every item when every order is solved', () {
    final r = shuffleUnsolved(['a', 'b', 'c'], Random(1), (_) => true);
    expect([...r]..sort(), ['a', 'b', 'c']);
  });
}
