import 'package:kodelima/logic/parsons_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('places a new item at the top or the end', () {
    expect(placeAt(['a', 'b'], 'x', 0), ['x', 'a', 'b']);
    expect(placeAt(['a', 'b'], 'x', 2), ['a', 'b', 'x']);
  });

  test('moves an item already in the list', () {
    expect(placeAt(['a', 'b', 'c'], 'a', 3), ['b', 'c', 'a']);
    expect(placeAt(['a', 'b', 'c'], 'c', 0), ['c', 'a', 'b']);
    expect(placeAt(['a', 'b', 'c'], 'a', 2), ['b', 'a', 'c']);
  });

  test('same slot is a no-op', () {
    expect(placeAt(['a', 'b', 'c'], 'b', 1), ['a', 'b', 'c']);
    expect(placeAt(['a', 'b', 'c'], 'b', 2), ['a', 'b', 'c']);
  });
}
