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

  test('course has every exercise kind', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final steps = [for (final l in course.lessons) ...l.steps];
    expect(steps.whereType<MultipleChoiceStep>(), isNotEmpty);
    expect(steps.whereType<ParsonsStep>(), isNotEmpty);
    expect(steps.whereType<FillBlankStep>(), isNotEmpty);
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
