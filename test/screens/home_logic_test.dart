import 'package:codagame/screens/home_logic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  final course = testCourse();
  final a = course.chapters[0], b = course.chapters[1];

  test('chapterStatus covers every case', () {
    expect(chapterStatus(b, {}), 'Segera hadir');
    expect(chapterStatus(a, {}), 'Belum mulai');
    expect(chapterStatus(a, {'a/01-one'}), '1 dari 3 selesai');
    expect(chapterStatus(a, {'a/01-one', 'a/02-two', 'a/03-three'}), 'Selesai');
  });

  test('totalXp sums finished lessons only', () {
    expect(totalXp(course, {}), 0);
    expect(totalXp(course, {'a/01-one', 'x/unknown'}), 10);
  });
}
