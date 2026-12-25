import 'dart:convert';

import 'package:material_ui/material_ui.dart' show IconData, Icons;

/// Lesson content models. Every `fromJson` rejects malformed data with a
/// [FormatException] whose message starts with the field path.

Never _fail(String path, String problem) =>
    throw FormatException('$path: $problem');

Map<String, Object?> _map(Object? v, String path) =>
    v is Map<String, Object?> ? v : _fail(path, 'must be an object');

T _field<T>(Map<String, Object?> m, String key, String path) {
  final v = m[key];
  if (v is T) return v;
  return _fail(
    '$path$key',
    v == null ? 'is missing' : 'must be ${T.toString()}',
  );
}

String _str(Map<String, Object?> m, String key, String path) {
  final s = _field<String>(m, key, path);
  return s.trim().isEmpty ? _fail('$path$key', 'must not be empty') : s;
}

List<Object?> _list(Map<String, Object?> m, String key, String path) =>
    _field<List<Object?>>(m, key, path);

List<String> _strings(Map<String, Object?> m, String key, String path) => [
  for (final (i, v) in _list(m, key, path).indexed)
    v is String ? v : _fail('$path$key[$i]', 'must be a string'),
];

/// The names content may use. Listed here so unused icons stay out of the app.
const _icons = <String, IconData>{
  'code': Icons.code,
  'css': Icons.css_outlined,
  'description': Icons.description_outlined,
  'format_list_bulleted': Icons.format_list_bulleted,
  'format_size': Icons.format_size,
  'handyman': Icons.handyman_outlined,
  'html': Icons.html_outlined,
  'image': Icons.image_outlined,
  'javascript': Icons.javascript_outlined,
  'keyboard_return': Icons.keyboard_return,
  'add_box': Icons.add_box_outlined,
  'ads_click': Icons.ads_click,
  'border_outer': Icons.border_outer,
  'calculate': Icons.calculate_outlined,
  'call_split': Icons.call_split,
  'data_array': Icons.data_array,
  'edit_note': Icons.edit_note,
  'functions': Icons.functions,
  'inventory': Icons.inventory_2_outlined,
  'hourglass': Icons.hourglass_empty,
  'keyboard': Icons.keyboard_outlined,
  'label': Icons.label_outline,
  'low_priority': Icons.low_priority,
  'padding': Icons.padding_outlined,
  'palette': Icons.palette_outlined,
  'phone': Icons.phone_android,
  'repeat': Icons.repeat,
  'terminal': Icons.terminal,
  'view_column': Icons.view_column_outlined,
  'layers': Icons.layers_outlined,
  'link': Icons.link,
  'sell': Icons.sell_outlined,
  'title': Icons.title,
  'view_agenda': Icons.view_agenda_outlined,
  'web': Icons.web,
  'widgets': Icons.widgets_outlined,
};

IconData _icon(Map<String, Object?> m, String path) {
  final name = _str(m, 'icon', path);
  return _icons[name] ?? _fail('${path}icon', 'unknown icon "$name"');
}

class Choice {
  const Choice(this.id, this.text);
  final String id;
  final String text;
}

sealed class LessonStep {
  const LessonStep();

  factory LessonStep.fromJson(Object? json, String path) {
    final m = _map(json, path);
    final p = '$path.';
    return switch (_str(m, 'kind', p)) {
      'explain' => ExplainStep(
        _str(m, 'markdown', p),
        m['code'] == null ? null : _str(m, 'code', p),
        m['result'] == null || !_field<bool>(m, 'result', p)
            ? null
            : CodeProgram(
                language: m['language'] == null ? 'html' : _language(m, p),
                code: _str(m, 'code', p),
                html: m['html'] == null ? '' : _str(m, 'html', p),
              ),
      ),
      'multiple_choice' => MultipleChoiceStep._fromJson(m, p),
      'parsons' => ParsonsStep._fromJson(m, p),
      'fill_blank' => FillBlankStep._fromJson(m, p),
      'code_edit' => CodeEditStep._fromJson(m, p),
      final kind => _fail('${p}kind', 'unsupported kind "$kind"'),
    };
  }
}

class ExplainStep extends LessonStep {
  const ExplainStep(this.markdown, [this.code, this.program]);
  final String markdown;
  final String? code;

  /// Runs [code], to show what it makes under it; null shows the code alone.
  final CodeProgram? program;
}

/// A step the learner answers. Every answer is a list of ids, tokens or code.
sealed class Exercise extends LessonStep {
  const Exercise();
  String get id;
  String get prompt;
  List<String> get hints;
  bool isCorrect(List<String> answer);

  /// Checks to run on [programFor]; empty when [isCorrect] decides.
  List<Check> get checks => const [];

  /// The code to run for [answer], or null when nothing has to run.
  CodeProgram? programFor(List<String> answer) => null;

  /// [answer] as a person reads it, without ids.
  String textOf(List<String> answer);
}

/// Code to run in the sandbox. [html] is the fixed page for css and js.
class CodeProgram {
  const CodeProgram({
    required this.language,
    required this.code,
    this.html = '',
  });
  final String language;
  final String code;

  /// Whether it makes a page to look at; a script without one only prints.
  bool get hasPage => language != 'js' || html.isNotEmpty;
  final String html;
}

String _language(Map<String, Object?> m, String p) {
  final language = _str(m, 'language', p);
  return const {'html', 'css', 'js'}.contains(language)
      ? language
      : _fail('${p}language', 'must be html, css or js');
}

/// One thing the sandbox verifies about the learner's code.
class Check {
  const Check({
    required this.kind,
    required this.label,
    required this.message,
    this.args = const {},
  });

  factory Check._fromJson(Object? json, String path) {
    final m = _map(json, path);
    final p = '$path.';
    final kind = _str(m, 'kind', p);
    String selector() => _str(m, 'selector', p);
    String name() => switch (_str(m, 'name', p)) {
      final n when RegExp(r'^[A-Za-z_$][\w$]*$').hasMatch(n) => n,
      _ => _fail('${p}name', 'must be a JavaScript name'),
    };
    Object? value() =>
        m.containsKey('value') ? m['value'] : _fail('${p}value', 'is missing');
    final args = switch (kind) {
      'selectorExists' || 'textNotEmpty' => {'selector': selector()},
      'elementCount' when m.containsKey('min') => {
        'selector': selector(),
        'min': switch (_field<int>(m, 'min', p)) {
          < 1 => _fail('${p}min', 'must be 1 or more'),
          final n => n,
        },
      },
      'elementCount' => {
        'selector': selector(),
        'count': switch (_field<int>(m, 'count', p)) {
          < 0 => _fail('${p}count', 'must be 0 or more'),
          final n => n,
        },
      },
      'textContains' => {'selector': selector(), 'text': _str(m, 'text', p)},
      'attributeEquals' => {
        'selector': selector(),
        'attribute': _str(m, 'attribute', p),
        'value': _field<String>(m, 'value', p),
      },
      'computedStyleEquals' || 'computedStyleNot' => {
        'selector': selector(),
        'property': _str(m, 'property', p),
        'value': _str(m, 'value', p),
      },
      'consoleOutputEquals' => {'lines': _strings(m, 'lines', p)},
      'functionReturns' => {
        'name': name(),
        'args': _list(m, 'args', p),
        'value': value(),
      },
      'outputWith' => {
        'name': name(),
        'value': value(),
        'lines': _strings(m, 'lines', p),
      },
      'tagsClosed' || 'headHasNoContent' || 'noErrors' => <String, Object?>{},
      _ => _fail('${p}kind', 'unsupported check "$kind"'),
    };
    return Check(
      kind: kind,
      label: _str(m, 'label', p),
      message: _str(m, 'message', p),
      args: {
        ...args,
        if (m.containsKey('act'))
          'act': [
            for (final (i, a) in _list(m, 'act', p).indexed)
              _act(a, '${p}act[$i]'),
          ],
      },
    );
  }

  /// What to do on the page before looking: tap an element, or type in one.
  static Map<String, Object?> _act(Object? json, String path) {
    final m = _map(json, path);
    final p = '$path.';
    return {
      'selector': _str(m, 'selector', p),
      if (m.containsKey('text')) 'text': _field<String>(m, 'text', p),
    };
  }

  final String kind;

  /// Shown when the check passes, and [message] when it fails.
  final String label;
  final String message;
  final Map<String, Object?> args;

  Map<String, Object?> toJson() => {'kind': kind, ...args};
}

List<Check> _checks(Map<String, Object?> m, String p) {
  final checks = [
    for (final (i, c) in _list(m, 'checks', p).indexed)
      Check._fromJson(c, '${p}checks[$i]'),
  ];
  return checks.isEmpty ? _fail('${p}checks', 'needs at least 1') : checks;
}

List<String> _hints(Map<String, Object?> m, String p) {
  final hints = _strings(m, 'hints', p);
  if (hints.isEmpty || hints.length > 3) {
    _fail('${p}hints', 'needs 1 to 3 hints');
  }
  return hints;
}

/// String lists of a list field, e.g. `solutions` or `accepted`.
List<List<String>> _stringLists(Map<String, Object?> m, String key, String p) =>
    [
      for (final (i, v) in _list(m, key, p).indexed)
        v is List<Object?> && v.every((e) => e is String)
            ? v.cast<String>()
            : _fail('$p$key[$i]', 'must be a list of strings'),
    ];

bool _oneOf(List<List<String>> options, List<String> answer) =>
    options.any((o) => _same(o, answer));

bool _same(List<String> a, List<String> b) =>
    a.length == b.length && a.indexed.every((e) => b[e.$1] == e.$2);

class MultipleChoiceStep extends Exercise {
  const MultipleChoiceStep({
    required this.id,
    required this.prompt,
    required this.hints,
    required this.choices,
    required this.answerId,
    this.code,
  });

  factory MultipleChoiceStep._fromJson(Map<String, Object?> m, String p) {
    final hints = _hints(m, p);
    final choices = [
      for (final (i, c) in _list(m, 'choices', p).indexed)
        () {
          final cm = _map(c, '${p}choices[$i]');
          final cp = '${p}choices[$i].';
          return Choice(_str(cm, 'id', cp), _str(cm, 'text', cp));
        }(),
    ];
    final ids = choices.map((c) => c.id).toSet();
    if (choices.length < 2 || ids.length != choices.length) {
      _fail('${p}choices', 'needs at least 2 choices with unique ids');
    }
    final answerId = _str(m, 'answerId', p);
    if (!ids.contains(answerId)) {
      _fail('${p}answerId', '"$answerId" is not one of the choices');
    }
    return MultipleChoiceStep(
      id: _str(m, 'id', p),
      prompt: _str(m, 'prompt', p),
      hints: hints,
      choices: choices,
      answerId: answerId,
      code: m['code'] == null ? null : _str(m, 'code', p),
    );
  }

  @override
  final String id;
  @override
  final String prompt;
  @override
  final List<String> hints;
  final List<Choice> choices;
  final String answerId;

  /// Optional code shown under the prompt, so the question stands alone.
  final String? code;

  @override
  bool isCorrect(List<String> answer) =>
      answer.length == 1 && answer.single == answerId;

  @override
  String textOf(List<String> answer) =>
      choices.firstWhere((c) => c.id == answer.single).text;
}

class ParsonsLine {
  const ParsonsLine(this.id, this.code);
  final String id;
  final String code;
}

/// Lines to put in order. Lines in no solution are distractors.
class ParsonsStep extends Exercise {
  const ParsonsStep({
    required this.id,
    required this.prompt,
    required this.hints,
    required this.lines,
    required this.solutions,
  });

  factory ParsonsStep._fromJson(Map<String, Object?> m, String p) {
    final hints = _hints(m, p);
    final lines = [
      for (final (i, l) in _list(m, 'lines', p).indexed)
        () {
          final lm = _map(l, '${p}lines[$i]');
          final lp = '${p}lines[$i].';
          return ParsonsLine(_str(lm, 'id', lp), _str(lm, 'code', lp));
        }(),
    ];
    final ids = lines.map((l) => l.id).toSet();
    if (lines.length < 2 || ids.length != lines.length) {
      _fail('${p}lines', 'needs at least 2 lines with unique ids');
    }
    final solutions = _stringLists(m, 'solutions', p);
    if (solutions.isEmpty) _fail('${p}solutions', 'needs at least 1 order');
    for (final (i, s) in solutions.indexed) {
      if (s.isEmpty || s.toSet().length != s.length || !ids.containsAll(s)) {
        _fail('${p}solutions[$i]', 'must use known line ids, each once');
      }
    }
    // Group solutions by the lines they use: if every ordering of one group
    // is a solution, any shuffle already reads as solved.
    final bySet = <String, Set<String>>{};
    for (final s in solutions) {
      (bySet[([...s]..sort()).join('\u0000')] ??= {}).add(s.join('\u0000'));
    }
    for (final entry in bySet.entries) {
      var orderings = 1;
      for (var k = 2; k <= entry.key.split('\u0000').length; k++) {
        orderings *= k;
      }
      if (entry.value.length >= orderings) {
        _fail('${p}solutions', 'every order is correct, nothing to solve');
      }
    }
    return ParsonsStep(
      id: _str(m, 'id', p),
      prompt: _str(m, 'prompt', p),
      hints: hints,
      lines: lines,
      solutions: solutions,
    );
  }

  @override
  final String id;
  @override
  final String prompt;
  @override
  final List<String> hints;
  final List<ParsonsLine> lines;
  final List<List<String>> solutions;

  @override
  bool isCorrect(List<String> answer) => _oneOf(solutions, answer);

  @override
  String textOf(List<String> answer) =>
      [for (final id in answer) lines.firstWhere((l) => l.id == id).code]
          .join('\n');

  /// Whether [order] already reads as a solution once unused lines are skipped.
  bool readsSolved(List<String> order) => solutions.any(
    (s) => _same([
      for (final id in order)
        if (s.contains(id)) id,
    ], s),
  );
}

/// Code with `___` blanks filled by tapping tokens.
class FillBlankStep extends Exercise {
  const FillBlankStep({
    required this.id,
    required this.prompt,
    required this.hints,
    required this.template,
    required this.tokens,
    this.accepted = const [],
    this.checks = const [],
    this.solution = const [],
    this.language = 'html',
    this.html = '',
  });

  factory FillBlankStep._fromJson(Map<String, Object?> m, String p) {
    final hints = _hints(m, p);
    final template = _str(m, 'template', p);
    final blanks = blank.allMatches(template).length;
    if (blanks == 0) _fail('${p}template', 'needs at least 1 ___ blank');
    final tokens = _strings(m, 'tokens', p);
    if (tokens.length < 2 || tokens.toSet().length != tokens.length) {
      _fail('${p}tokens', 'needs at least 2 unique tokens');
    }
    if (m.containsKey('accepted') == m.containsKey('checks')) {
      _fail('${p}accepted', 'needs either accepted or checks');
    }
    final runs = m.containsKey('checks');
    final solution = runs ? _strings(m, 'solution', p) : const <String>[];
    if (runs &&
        (solution.length != blanks || !solution.every(tokens.contains))) {
      _fail('${p}solution', 'needs one known token per blank');
    }
    final accepted = runs
        ? const <List<String>>[]
        : _stringLists(m, 'accepted', p);
    if (!runs && accepted.isEmpty) {
      _fail('${p}accepted', 'needs at least 1 fill');
    }
    for (final (i, a) in accepted.indexed) {
      if (a.length != blanks || !a.every(tokens.contains)) {
        _fail('${p}accepted[$i]', 'needs one known token per blank');
      }
    }
    return FillBlankStep(
      id: _str(m, 'id', p),
      prompt: _str(m, 'prompt', p),
      hints: hints,
      template: template,
      tokens: tokens,
      accepted: accepted,
      checks: runs ? _checks(m, p) : const [],
      solution: solution,
      language: m['language'] == null ? 'html' : _language(m, p),
      html: m['html'] == null ? '' : _str(m, 'html', p),
    );
  }

  static const blank = '___';

  @override
  final String id;
  @override
  final String prompt;
  @override
  final List<String> hints;
  final String template;
  final List<String> tokens;

  /// Correct fills, for questions that are not code. Empty with [checks].
  final List<List<String>> accepted;
  @override
  final List<Check> checks;

  /// A fill that passes [checks]; tests run it.
  final List<String> solution;
  final String language;
  final String html;

  int get blankCount => blank.allMatches(template).length;

  @override
  bool isCorrect(List<String> answer) => _oneOf(accepted, answer);

  @override
  CodeProgram? programFor(List<String> answer) => checks.isEmpty
      ? null
      : CodeProgram(language: language, code: textOf(answer), html: html);

  @override
  String textOf(List<String> answer) {
    var i = 0;
    return template.replaceAllMapped(blank, (_) => answer[i++]);
  }
}

/// Code the learner types; its answer is the one string `[code]`.
class CodeEditStep extends Exercise {
  const CodeEditStep({
    required this.id,
    required this.prompt,
    required this.hints,
    required this.language,
    required this.starter,
    required this.solution,
    required this.checks,
    this.html = '',
  });

  factory CodeEditStep._fromJson(Map<String, Object?> m, String p) =>
      CodeEditStep(
        id: _str(m, 'id', p),
        prompt: _str(m, 'prompt', p),
        hints: _hints(m, p),
        language: _language(m, p),
        starter: _field<String>(m, 'starter', p),
        solution: _str(m, 'solution', p),
        checks: _checks(m, p),
        html: m['html'] == null ? '' : _str(m, 'html', p),
      );

  @override
  final String id;
  @override
  final String prompt;
  @override
  final List<String> hints;
  final String language;
  final String starter;

  /// Code that passes [checks]; tests run it.
  final String solution;
  @override
  final List<Check> checks;
  final String html;

  @override
  bool isCorrect(List<String> answer) =>
      throw UnsupportedError('Only running the code can tell');

  @override
  CodeProgram programFor(List<String> answer) =>
      CodeProgram(language: language, code: answer.single, html: html);

  @override
  String textOf(List<String> answer) => answer.single;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.icon,
    required this.minutes,
    required this.xp,
    required this.steps,
  });

  factory Lesson.fromJson(Object? json, {required String expectedId}) {
    final m = _map(json, expectedId);
    final id = _str(m, 'id', '');
    if (id != expectedId) _fail('id', '"$id" must be "$expectedId"');
    final minutes = _field<int>(m, 'minutes', '');
    final longest = _isProject(id) ? 20 : 5;
    if (minutes < 3 || minutes > longest) {
      _fail('minutes', 'must be 3 to $longest');
    }
    final xp = _field<int>(m, 'xp', '');
    if (xp <= 0) _fail('xp', 'must be above 0');
    final steps = [
      for (final (i, s) in _list(m, 'steps', '').indexed)
        LessonStep.fromJson(s, 'steps[$i]'),
    ];
    if (steps.isEmpty) _fail('steps', 'must not be empty');
    return Lesson(
      id: id,
      title: _str(m, 'title', ''),
      icon: _icon(m, ''),
      minutes: minutes,
      xp: xp,
      steps: steps,
    );
  }

  final String id;
  final String title;
  final IconData icon;
  final int minutes;
  final int xp;
  final List<LessonStep> steps;

  /// The mini project at the end of a chapter: longer, and its code is kept.
  bool get isProject => _isProject(id);
}

bool _isProject(String lessonId) => lessonId.endsWith('/project');

class Chapter {
  const Chapter({
    required this.id,
    required this.title,
    required this.icon,
    required this.description,
    required this.miniProject,
    required this.lessons,
  });

  factory Chapter.fromJson(
    Object? json, {
    required String id,
    required List<Lesson> lessons,
  }) {
    final m = _map(json, id);
    return Chapter(
      id: id,
      title: _str(m, 'title', ''),
      icon: _icon(m, ''),
      description: _str(m, 'description', ''),
      miniProject: _str(m, 'miniProject', ''),
      lessons: lessons,
    );
  }

  final String id;
  final String title;
  final IconData icon;
  final String description;
  final String miniProject;
  final List<Lesson> lessons;
}

/// A class announced before anything of it is written.
typedef SoonClass = ({String title, IconData icon, String description});

/// Classes in the order to take them. A class can be in several.
class Roadmap {
  const Roadmap({
    required this.title,
    required this.description,
    required this.sections,
  });

  final String title;
  final String description;

  /// Empty while the roadmap is still to come. A part without any class is
  /// itself still to come.
  final List<({String title, List<Chapter> chapters, List<SoonClass> soon})>
  sections;

  List<Chapter> get chapters => [for (final s in sections) ...s.chapters];
}

/// Every class ([chapters]) and the [roadmaps] made of them.
class Course {
  Course(
    this.chapters, {
    required this.roadmaps,
    this.soon = const [],
    this.added = const [],
  });

  final List<Chapter> chapters;

  /// The first one always has classes.
  final List<Roadmap> roadmaps;

  final List<SoonClass> soon;

  /// The classes to show as new on Beranda.
  final List<Chapter> added;

  late final List<Lesson> lessons = [for (final c in chapters) ...c.lessons];

  Lesson? lessonById(String id) => lessons.where((l) => l.id == id).firstOrNull;

  Chapter chapterOf(Lesson lesson) =>
      chapters.firstWhere((c) => c.lessons.contains(lesson));

  Lesson? nextAfter(String lessonId) {
    final i = lessons.indexWhere((l) => l.id == lessonId);
    return i < 0 || i + 1 >= lessons.length ? null : lessons[i + 1];
  }
}

/// Loads `content/path.json`, each chapter and its lessons through [read],
/// which returns a file's text (asset bundle in the app, disk in tests).
Future<Course> loadCourse(Future<String> Function(String path) read) async {
  Future<Object?> json(String path) async {
    try {
      return jsonDecode(await read(path));
    } on FormatException catch (e) {
      throw FormatException('$path: invalid JSON (${e.message})');
    }
  }

  final path = _map(await json('content/path.json'), 'path.json');
  final seen = <String>{};
  final chapters = <Chapter>[];
  for (final id in _strings(path, 'chapters', 'path.json.')) {
    final file = 'content/$id/chapter.json';
    final cm = _map(await json(file), file);
    final lessons = <Lesson>[];
    for (final name in _strings(cm, 'lessons', '$file.')) {
      final lessonId = '$id/$name';
      if (!seen.add(lessonId)) _fail(lessonId, 'listed twice');
      final lessonFile = 'content/$lessonId.json';
      try {
        lessons.add(
          Lesson.fromJson(await json(lessonFile), expectedId: lessonId),
        );
      } on FormatException catch (e) {
        throw FormatException('$lessonFile: ${e.message}');
      }
    }
    chapters.add(Chapter.fromJson(cm, id: id, lessons: lessons));
  }
  final byId = {for (final c in chapters) c.id: c};
  if (byId.length != chapters.length) _fail('chapters', 'listed twice');
  List<Chapter> classes(Map<String, Object?> m, String key, String at) => [
    for (final id in _strings(m, key, at))
      byId[id] ?? _fail('$at$key', '"$id" is not a chapter'),
  ];
  final soon = <String, SoonClass>{};
  for (final (i, c) in _list(path, 'soon', 'path.json.').indexed) {
    final at = 'path.json.soon[$i].';
    final m = _map(c, 'path.json.soon[$i]');
    final title = _str(m, 'title', at);
    if (soon.containsKey(title)) _fail('${at}title', 'listed twice');
    soon[title] = (
      title: title,
      icon: _icon(m, at),
      description: _str(m, 'description', at),
    );
  }
  final roadmaps = <Roadmap>[];
  for (final (i, r) in _list(path, 'roadmaps', 'path.json.').indexed) {
    final at = 'path.json.roadmaps[$i].';
    final m = _map(r, 'path.json.roadmaps[$i]');
    final roadmap = Roadmap(
      title: _str(m, 'title', at),
      description: _str(m, 'description', at),
      sections: [
        for (final (j, s) in _list(m, 'sections', at).indexed)
          (
            title: _str(_map(s, '${at}sections[$j]'), 'title', at),
            chapters: classes(_map(s, '${at}sections[$j]'), 'chapters', at),
            soon: [
              for (final title in _strings(
                _map(s, '${at}sections[$j]'),
                'soon',
                at,
              ))
                soon[title] ?? _fail('${at}soon', '"$title" is not announced'),
            ],
          ),
      ],
    );
    final all = [
      ...roadmap.chapters,
      for (final s in roadmap.sections) ...s.soon,
    ];
    if (all.toSet().length != all.length) _fail('${at}sections', 'repeats');
    roadmaps.add(roadmap);
  }
  if (roadmaps.isEmpty || roadmaps.first.chapters.isEmpty) {
    _fail('path.json.roadmaps', 'the first must have chapters');
  }
  return Course(
    chapters,
    roadmaps: roadmaps,
    added: classes(path, 'new', 'path.json.'),
    soon: [...soon.values],
  );
}
