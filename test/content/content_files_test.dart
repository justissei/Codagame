import 'dart:io';

import 'package:codagame/logic/content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all content loads and validates', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    expect(course.chapters, hasLength(3));
    expect(course.lessons, hasLength(3));
    expect(course.lessons.first.id, 'html-basics/01-what-is-html');
  });

  test('no em dash in content', () {
    for (final f in Directory('content').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.json')) {
        expect(
          f.readAsStringSync().contains('\u2014'),
          isFalse,
          reason: f.path,
        );
      }
    }
  });
}
