import 'dart:convert';

import 'package:kodelima/logic/content.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> validLesson({String id = 'c/01-x'}) => {
  'id': id,
  'title': 'Judul',
  'icon': 'code',
  'minutes': 3,
  'xp': 10,
  'steps': [
    {'kind': 'explain', 'markdown': 'Halo **dunia**', 'code': '<p>hi</p>'},
    {
      'kind': 'multiple_choice',
      'id': 'q1',
      'prompt': 'Pilih?',
      'hints': ['Petunjuk'],
      'choices': [
        {'id': 'a', 'text': 'A'},
        {'id': 'b', 'text': 'B'},
      ],
      'answerId': 'b',
    },
  ],
};

Map<String, Object?> question(Map<String, Object?> l) =>
    (l['steps']! as List)[1] as Map<String, Object?>;

void expectBad(Map<String, Object?> json, [String? inMessage]) {
  expect(
    () => Lesson.fromJson(json, expectedId: 'c/01-x'),
    throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        contains(inMessage ?? ''),
      ),
    ),
  );
}

void main() {
  test('valid lesson parses', () {
    final l = Lesson.fromJson(validLesson(), expectedId: 'c/01-x');
    expect(l.steps, hasLength(2));
    expect(l.steps[0], isA<ExplainStep>());
    final q = l.steps[1] as MultipleChoiceStep;
    expect(q.answerId, 'b');
    expect(q.choices.map((c) => c.id), ['a', 'b']);
  });

  group('rejects', () {
    test(
      'missing title',
      () => expectBad(validLesson()..remove('title'), 'title'),
    );
    test(
      'minutes as string',
      () => expectBad(validLesson()..['minutes'] = '3', 'minutes'),
    );
    test(
      'minutes above 5',
      () => expectBad(validLesson()..['minutes'] = 6, 'minutes'),
    );
    test('xp of 0', () => expectBad(validLesson()..['xp'] = 0, 'xp'));
    test('no steps', () => expectBad(validLesson()..['steps'] = [], 'steps'));
    test('no hints', () {
      final l = validLesson();
      question(l)['hints'] = <String>[];
      expectBad(l, 'steps[1].hints');
    });
    test('four hints', () {
      final l = validLesson();
      question(l)['hints'] = ['1', '2', '3', '4'];
      expectBad(l, 'steps[1].hints');
    });
    test('duplicate choice ids', () {
      final l = validLesson();
      question(l)['choices'] = [
        {'id': 'a', 'text': 'A'},
        {'id': 'a', 'text': 'B'},
      ];
      expectBad(l, 'steps[1].choices');
    });
    test('answerId not a choice', () {
      final l = validLesson();
      question(l)['answerId'] = 'z';
      expectBad(l, 'steps[1].answerId');
    });
    test('unsupported kind', () {
      final l = validLesson();
      question(l)['kind'] = 'video';
      expectBad(l, 'steps[1].kind');
    });
    test(
      'id not matching file',
      () => expectBad(validLesson(id: 'c/02-y'), 'id'),
    );
  });

  Future<String> Function(String) reader(Map<String, Object?> files) =>
      (path) async {
        final f = files[path];
        if (f == null) throw StateError('missing $path');
        return jsonEncode(f);
      };

  final files = <String, Object?>{
    'content/path.json': {
      'chapters': ['c', 'd'],
      'roadmaps': [
        {
          'title': 'Satu',
          'description': 'Desc',
          'sections': [
            {
              'title': 'Bagian',
              'chapters': ['d', 'c'],
              'soon': ['React'],
            },
            {'title': 'Nanti', 'chapters': <String>[], 'soon': <String>[]},
          ],
        },
        {'title': 'Dua', 'description': 'Desc', 'sections': <Object?>[]},
      ],
      'new': ['c'],
      'soon': [
        {'title': 'React', 'icon': 'code', 'description': 'Desc'},
      ],
    },
    'content/c/chapter.json': {
      'title': 'Bab C',
      'icon': 'code',
      'description': 'Desc',
      'miniProject': 'Proyek',
      'lessons': ['01-x', '02-y'],
    },
    'content/c/01-x.json': validLesson(),
    'content/c/02-y.json': validLesson(id: 'c/02-y'),
    'content/d/chapter.json': {
      'title': 'Bab D',
      'icon': 'code',
      'description': 'Desc',
      'miniProject': 'Proyek',
      'lessons': <String>[],
    },
  };

  test('loadCourse reads path order', () async {
    final course = await loadCourse(reader(files));
    expect(course.chapters.map((c) => c.id), ['c', 'd']);
    expect(course.lessons.map((l) => l.id), ['c/01-x', 'c/02-y']);
    expect(course.nextAfter('c/01-x')!.id, 'c/02-y');
    expect(course.nextAfter('c/02-y'), isNull);
    expect(course.chapterOf(course.lessons.first).title, 'Bab C');
    expect(course.lessonById('x/y'), isNull);
    expect(course.chapters[1].lessons, isEmpty);
  });

  test('loadCourse reads roadmaps in their own order', () async {
    final course = await loadCourse(reader(files));
    expect(course.roadmaps.map((r) => r.title), ['Satu', 'Dua']);
    expect(course.roadmaps.first.chapters.map((c) => c.id), ['d', 'c']);
    expect(course.roadmaps.first.chapters.last, same(course.chapters.first));
    expect(course.roadmaps.last.chapters, isEmpty);
    final [part, later] = course.roadmaps.first.sections;
    expect(part.title, 'Bagian');
    expect(part.soon.single, course.soon.single);
    expect(later.chapters, isEmpty);
    expect(later.soon, isEmpty);
    expect(course.added.single.id, 'c');
    expect(course.soon.single.title, 'React');
  });

  for (final (name, roadmaps) in <(String, Object?)>[
    ('missing', null),
    ('empty', <Object?>[]),
    (
      'first without classes',
      [
        {'title': 'A', 'description': 'D', 'sections': <Object?>[]},
      ],
    ),
    (
      'an unknown class',
      [
        {
          'title': 'A',
          'description': 'D',
          'sections': [
            {
              'title': 'S',
              'chapters': ['zz'],
              'soon': <String>[],
            },
          ],
        },
      ],
    ),
    (
      'a class twice',
      [
        {
          'title': 'A',
          'description': 'D',
          'sections': [
            {
              'title': 'S',
              'chapters': ['c'],
              'soon': <String>[],
            },
            {
              'title': 'T',
              'chapters': ['c'],
              'soon': <String>[],
            },
          ],
        },
      ],
    ),
    (
      'no title',
      [
        {
          'description': 'D',
          'sections': [
            {
              'title': 'S',
              'chapters': ['c'],
              'soon': <String>[],
            },
          ],
        },
      ],
    ),
    (
      'a class nobody announced',
      [
        {
          'title': 'A',
          'description': 'D',
          'sections': [
            {
              'title': 'S',
              'chapters': ['c'],
              'soon': ['Vue'],
            },
          ],
        },
      ],
    ),
    (
      'an announced class twice',
      [
        {
          'title': 'A',
          'description': 'D',
          'sections': [
            {
              'title': 'S',
              'chapters': ['c'],
              'soon': ['React', 'React'],
            },
          ],
        },
      ],
    ),
  ]) {
    test('roadmaps: $name throws', () {
      final bad = Map.of(files);
      bad['content/path.json'] = {
        ...bad['content/path.json']! as Map<String, Object?>,
        'roadmaps': roadmaps,
      };
      expect(loadCourse(reader(bad)), throwsFormatException);
    });
  }

  test('an explanation can run its code', () {
    ExplainStep step(Map<String, Object?> more) =>
        LessonStep.fromJson({'kind': 'explain', 'markdown': 'a', ...more}, 's')
            as ExplainStep;
    expect(step({'code': '<p>a</p>'}).program, isNull);
    expect(step({'code': 'a', 'result': false}).program, isNull);
    final css = step({
      'code': 'p {}',
      'result': true,
      'language': 'css',
      'html': '<p>a</p>',
    }).program!;
    expect((css.language, css.code, css.html), ('css', 'p {}', '<p>a</p>'));
    expect(() => step({'result': true}), throwsFormatException);
    expect(() => step({'code': 'a', 'result': 1}), throwsFormatException);
  });

  test('outputWith needs a name, a value and lines', () {
    const check = {
      'kind': 'outputWith',
      'label': 'a',
      'message': 'b',
      'name': 'nama',
      'value': 'Sari',
      'lines': ['Sari'],
    };
    LessonStep step(Map<String, Object?> check) => LessonStep.fromJson({
      'kind': 'code_edit',
      'id': 'q1',
      'prompt': 'a',
      'hints': ['a'],
      'language': 'js',
      'starter': '',
      'solution': 'a',
      'checks': [check],
    }, 's');
    expect((step(check) as CodeEditStep).checks.single.args['value'], 'Sari');
    for (final key in ['name', 'value', 'lines']) {
      expect(() => step({...check}..remove(key)), throwsFormatException);
    }
    expect(() => step({...check, 'name': 'a b'}), throwsFormatException);
  });

  test('a fill can work on a page, and a check can act on it', () {
    Map<String, Object?> json({Object? act}) => {
      'kind': 'fill_blank',
      'id': 'q1',
      'prompt': 'a',
      'hints': ['a'],
      'language': 'css',
      'html': '<p>a</p>',
      'template': '___ {}',
      'tokens': ['p', 'h1'],
      'solution': ['p'],
      'checks': [
        {'kind': 'noErrors', 'label': 'a', 'message': 'b', 'act': ?act},
      ],
    };
    final step = LessonStep.fromJson(
      json(
        act: [
          {'selector': 'p'},
          {'selector': 'input', 'text': ''},
        ],
      ),
      's',
    ) as FillBlankStep;
    expect(step.programFor(['p'])!.html, '<p>a</p>');
    expect(step.checks.single.toJson(), {
      'kind': 'noErrors',
      'act': [
        {'selector': 'p'},
        {'selector': 'input', 'text': ''},
      ],
    });
    for (final bad in [
      'p',
      [
        {'text': 'a'},
      ],
      [
        {'selector': 'p', 'text': 1},
      ],
    ]) {
      expect(
        () => LessonStep.fromJson(json(act: bad), 's'),
        throwsFormatException,
      );
    }
  });

  test('only a mini project may take longer than 5 minutes', () {
    expectBad(validLesson()..['minutes'] = 6, 'minutes');
    final project = Lesson.fromJson(
      validLesson(id: 'c/project')..['minutes'] = 15,
      expectedId: 'c/project',
    );
    expect(project.isProject, isTrue);
    expect(
      () => Lesson.fromJson(
        validLesson(id: 'c/project')..['minutes'] = 21,
        expectedId: 'c/project',
      ),
      throwsFormatException,
    );
  });

  for (final (name, icon) in [('missing', null), ('unknown', 'zz')]) {
    test('$name icon throws', () {
      expectBad(validLesson()..['icon'] = icon, 'icon');
      for (final file in ['content/c/chapter.json', 'content/path.json']) {
        final bad = Map.of(files);
        final m = {...bad[file]! as Map<String, Object?>};
        bad[file] = file.endsWith('path.json')
            ? {
                ...m,
                'soon': [
                  {'title': 'React', 'description': 'Desc', 'icon': icon},
                ],
              }
            : {...m, 'icon': icon};
        expect(loadCourse(reader(bad)), throwsFormatException);
      }
    });
  }

  test('duplicate lesson id across path throws', () async {
    final dup = Map.of(files)
      ..['content/c/chapter.json'] = {
        'title': 'Bab C',
        'icon': 'code',
        'description': 'Desc',
        'miniProject': 'Proyek',
        'lessons': ['01-x', '01-x'],
      };
    expect(loadCourse(reader(dup)), throwsFormatException);
  });
}
