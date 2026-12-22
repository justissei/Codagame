import 'dart:math';

/// A shuffled copy of [items] that is not already solved.
List<T> shuffleUnsolved<T>(
  List<T> items,
  Random random,
  bool Function(List<T>) isSolved,
) {
  for (var i = 0; i < 20; i++) {
    final copy = [...items]..shuffle(random);
    if (!isSolved(copy)) return copy;
  }
  return [...items.skip(1), ...items.take(1)];
}
