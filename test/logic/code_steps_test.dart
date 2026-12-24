import 'package:kodelima/logic/content.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> check([Map<String, Object?> extra = const {}]) => {
  'kind': 'selectorExists',
  'selector': 'h1',
  'label': 'Ada judul',
  'message': 'Belum ada judul',
  ...extra,
};

Map<String, Object?> codeEdit([Map<String, Object?> extra = const {}]) => {
  'kind': 'code_edit',
  'id': 'c1',
  'prompt': 'Tulis?',
  'hints': ['Petunjuk'],
  'language': 'html',
  'starter': '',
  'solution': '<h1>A</h1>',
  'checks': [check()],
  ...extra,
};

Map<String, Object?> fill([Map<String, Object?> extra = const {}]) => {
  'kind': 'fill_blank',
  'id': 'f1',
  'prompt': 'Isi?',
  'hints': ['Petunjuk'],
  'template': '<___>Aku</___>',
  'tokens': ['p', 'h1'],
  'checks': [check()],
  'solution': ['p', 'p'],
  ...extra,
};

LessonStep parse(Map<String, Object?> m) => LessonStep.fromJson(m, 'steps[0]');

void bad(Map<String, Object?> m, String field) => expect(
  () => parse(m),
  throwsA(
    isA<FormatException>().having(
      (e) => e.message,
      'message',
      startsWith('steps[0].$field'),
    ),
  ),
);

/// A code_edit whose only check is [c] with a label and a message.
Map<String, Object?> withCheck(Map<String, Object?> c) => codeEdit({
  'checks': [
    {'label': 'Ya', 'message': 'Belum', ...c},
  ],
});

void main() {
  test('code_edit parses and builds its program', () {
    final s = parse(codeEdit()) as CodeEditStep;
    final program = s.programFor(['<h1>A</h1>']);
    expect(program.code, '<h1>A</h1>');
    expect(program.language, 'html');
    expect(s.starter, '');
    expect(s.checks.single.label, 'Ada judul');
    expect(s.checks.single.message, 'Belum ada judul');
    expect(s.checks.single.toJson(), {
      'kind': 'selectorExists',
      'selector': 'h1',
    });
    expect(() => s.isCorrect(['x']), throwsUnsupportedError);
  });

  test('css and js keep the fixed page', () {
    final s = parse(codeEdit({'language': 'css', 'html': '<h1>A</h1>'}));
    final program = (s as CodeEditStep).programFor(['h1{}']);
    expect(program.html, '<h1>A</h1>');
    expect(program.language, 'css');
  });

  test('fill_blank with checks fills its template', () {
    final s = parse(fill()) as FillBlankStep;
    expect(s.programFor(['p', 'p'])!.code, '<p>Aku</p>');
    expect(s.solution, ['p', 'p']);
  });

  test('steps without checks have no program', () {
    final s = parse(
      fill({
          'accepted': [
            ['p', 'p'],
          ],
        })
        ..remove('checks')
        ..remove('solution'),
    );
    expect((s as FillBlankStep).programFor(['p', 'p']), isNull);
    expect(s.checks, isEmpty);
  });

  test('every check kind parses', () {
    for (final c in <Map<String, Object?>>[
      {'kind': 'selectorExists', 'selector': 'p'},
      {'kind': 'elementCount', 'selector': 'p', 'count': 0},
      {'kind': 'textContains', 'selector': 'p', 'text': 'a'},
      {
        'kind': 'attributeEquals',
        'selector': 'p',
        'attribute': 'id',
        'value': '',
      },
      {
        'kind': 'computedStyleEquals',
        'selector': 'p',
        'property': 'color',
        'value': 'red',
      },
      {'kind': 'tagsClosed'},
      {
        'kind': 'consoleOutputEquals',
        'lines': ['1'],
      },
      {
        'kind': 'functionReturns',
        'name': 'tambah',
        'args': [1, 2],
        'value': null,
      },
      {'kind': 'noErrors'},
    ]) {
      final s = parse(withCheck(c)) as CodeEditStep;
      expect(s.checks.single.toJson(), c);
    }
  });

  group('rejects', () {
    test('unknown check kind', () {
      bad(withCheck({'kind': 'magic'}), 'checks[0].kind');
    });
    test('missing label or message', () {
      bad(
        codeEdit({
          'checks': [check()..remove('label')],
        }),
        'checks[0].label',
      );
      bad(
        codeEdit({
          'checks': [check()..remove('message')],
        }),
        'checks[0].message',
      );
    });
    test('missing or mistyped check fields', () {
      bad(withCheck({'kind': 'selectorExists'}), 'checks[0].selector');
      for (final count in [-1, '2']) {
        bad(
          withCheck({'kind': 'elementCount', 'selector': 'p', 'count': count}),
          'checks[0].count',
        );
      }
      final call = {'kind': 'functionReturns', 'args': <Object?>[]};
      bad(withCheck({...call, 'name': 'a b', 'value': 1}), 'checks[0].name');
      bad(withCheck({...call, 'name': 'a'}), 'checks[0].value');
      bad(
        withCheck({
          'kind': 'consoleOutputEquals',
          'lines': [1],
        }),
        'checks[0].lines[0]',
      );
    });
    test(
      'empty checks',
      () => bad(codeEdit({'checks': <Object?>[]}), 'checks'),
    );
    test(
      'unknown language',
      () => bad(codeEdit({'language': 'php'}), 'language'),
    );
    test('missing solution', () {
      bad(codeEdit()..remove('solution'), 'solution');
    });
    test(
      'missing starter',
      () => bad(codeEdit()..remove('starter'), 'starter'),
    );
    test('fill_blank with both or neither way to check', () {
      bad(
        fill({
          'accepted': [
            ['p', 'p'],
          ],
        }),
        'accepted',
      );
      bad(fill()..remove('checks'), 'accepted');
    });
    test('fill_blank solution that does not fit', () {
      bad(
        fill({
          'solution': ['p'],
        }),
        'solution',
      );
      bad(
        fill({
          'solution': ['p', 'x'],
        }),
        'solution',
      );
    });
  });
}
