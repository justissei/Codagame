import 'package:kodelima/logic/content.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> parsons() => {
  'kind': 'parsons',
  'id': 'p1',
  'prompt': 'Susun?',
  'hints': ['Petunjuk'],
  'lines': [
    {'id': 'a', 'code': '<p>'},
    {'id': 'b', 'code': 'Halo'},
    {'id': 'c', 'code': '</p>'},
    {'id': 'd', 'code': '<h1>'},
  ],
  'solutions': [
    ['a', 'b', 'c'],
    ['b', 'a', 'c'],
  ],
};

Map<String, Object?> fill() => {
  'kind': 'fill_blank',
  'id': 'f1',
  'prompt': 'Isi?',
  'hints': ['Petunjuk'],
  'template': '<___>Halo</___>',
  'tokens': ['h1', 'p'],
  'accepted': [
    ['h1', 'h1'],
  ],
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

void main() {
  test('an answer reads as text, not as ids', () {
    final choice = MultipleChoiceStep(
      id: 'q1',
      prompt: 'Pilih?',
      hints: const ['Petunjuk'],
      choices: const [Choice('x', 'Salah'), Choice('y', 'Benar')],
      answerId: 'y',
    );
    expect(choice.textOf(['x']), 'Salah');
    expect((parse(parsons()) as Exercise).textOf(['c', 'a']), '</p>\n<p>');
    expect((parse(fill()) as Exercise).textOf(['h1', 'p']), '<h1>Halo</p>');
    const code = CodeEditStep(
      id: 'c1',
      prompt: 'Tulis?',
      hints: ['Petunjuk'],
      language: 'html',
      starter: '',
      solution: '<p>',
      checks: [],
    );
    expect(code.textOf(['<p>\n']), '<p>\n');
  });

  group('parsons rejects', () {
    test('fewer than 2 lines', () {
      bad(
        parsons()
          ..['lines'] = [
            {'id': 'a', 'code': '<p>'},
          ],
        'lines',
      );
    });
    test('duplicate line id', () {
      bad(
        parsons()
          ..['lines'] = [
            {'id': 'a', 'code': '<p>'},
            {'id': 'a', 'code': 'Halo'},
          ],
        'lines',
      );
    });
    test('empty code', () {
      final m = parsons();
      ((m['lines']! as List)[0] as Map)['code'] = ' ';
      bad(m, 'lines[0].code');
    });
    test('no solutions', () => bad(parsons()..['solutions'] = [], 'solutions'));
    test('empty solution', () {
      bad(parsons()..['solutions'] = [<String>[]], 'solutions[0]');
    });
    test('unknown id in solution', () {
      bad(
        parsons()
          ..['solutions'] = [
            ['a', 'z'],
          ],
        'solutions[0]',
      );
    });
    test('id twice in solution', () {
      bad(
        parsons()
          ..['solutions'] = [
            ['a', 'a'],
          ],
        'solutions[0]',
      );
    });
    test('every ordering is a solution', () {
      bad(
        parsons()
          ..['lines'] = [
            {'id': 'a', 'code': '<p>'},
            {'id': 'b', 'code': 'Halo'},
          ]
          ..['solutions'] = [
            ['a', 'b'],
            ['b', 'a'],
          ],
        'solutions',
      );
    });
    test('every ordering of the used lines is a solution', () {
      bad(
        parsons()
          ..['solutions'] = [
            ['a', 'b'],
            ['b', 'a'],
          ],
        'solutions',
      );
    });
    test('no hints', () => bad(parsons()..['hints'] = [], 'hints'));
    test(
      'four hints',
      () => bad(parsons()..['hints'] = ['1', '2', '3', '4'], 'hints'),
    );
  });

  group('fill_blank rejects', () {
    test(
      'template without blank',
      () => bad(fill()..['template'] = '<p>Halo</p>', 'template'),
    );
    test('one token', () => bad(fill()..['tokens'] = ['h1'], 'tokens'));
    test(
      'duplicate tokens',
      () => bad(fill()..['tokens'] = ['h1', 'h1'], 'tokens'),
    );
    test('no accepted', () => bad(fill()..['accepted'] = [], 'accepted'));
    test('fill of wrong length', () {
      bad(
        fill()
          ..['accepted'] = [
            ['h1'],
          ],
        'accepted[0]',
      );
    });
    test('fill with unknown token', () {
      bad(
        fill()
          ..['accepted'] = [
            ['h1', 'div'],
          ],
        'accepted[0]',
      );
    });
  });

  test('parsons accepts either listed order', () {
    final s = parse(parsons()) as ParsonsStep;
    expect(s.lines.map((l) => l.code), ['<p>', 'Halo', '</p>', '<h1>']);
    expect(s.isCorrect(['a', 'b', 'c']), isTrue);
    expect(s.isCorrect(['b', 'a', 'c']), isTrue);
    expect(s.isCorrect(['a', 'c', 'b']), isFalse);
    expect(s.isCorrect(['a', 'b', 'c', 'd']), isFalse);
  });

  test('fill_blank checks fills', () {
    final s = parse(fill()) as FillBlankStep;
    expect(s.blankCount, 2);
    expect(s.isCorrect(['h1', 'h1']), isTrue);
    expect(s.isCorrect(['h1', 'p']), isFalse);
  });

  test('multiple choice isCorrect', () {
    const s = MultipleChoiceStep(
      id: 'q',
      prompt: 'P?',
      hints: ['h'],
      choices: [Choice('x', 'X'), Choice('y', 'Y')],
      answerId: 'y',
    );
    expect(s.isCorrect(['y']), isTrue);
    expect(s.isCorrect(['x']), isFalse);
  });

  test('readsSolved ignores lines a solution does not use', () {
    final step = parse(parsons()) as ParsonsStep;
    expect(step.readsSolved(['a', 'd', 'b', 'c']), isTrue);
    expect(step.readsSolved(['d', 'b', 'a', 'c']), isTrue);
    expect(step.readsSolved(['c', 'd', 'b', 'a']), isFalse);
  });

  group('multiple_choice code', () {
    Map<String, Object?> mc() => {
      'kind': 'multiple_choice',
      'id': 'q',
      'prompt': 'Apa yang tampil?',
      'hints': ['h'],
      'choices': [
        {'id': 'a', 'text': 'A'},
        {'id': 'b', 'text': 'B'},
      ],
      'answerId': 'a',
    };
    test('is optional', () {
      expect((parse(mc()) as MultipleChoiceStep).code, isNull);
    });
    test('is read when given', () {
      final step = parse(mc()..['code'] = '<p>Hai</p>') as MultipleChoiceStep;
      expect(step.code, '<p>Hai</p>');
    });
    test('must be text', () => bad(mc()..['code'] = 3, 'code'));
  });
}
