import 'dart:convert';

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
      ),
      'multiple_choice' => MultipleChoiceStep._fromJson(m, p),
      final kind => _fail('${p}kind', 'unsupported kind "$kind"'),
    };
  }
}

class ExplainStep extends LessonStep {
  const ExplainStep(this.markdown, [this.code]);
  final String markdown;
  final String? code;
}

class MultipleChoiceStep extends LessonStep {
  const MultipleChoiceStep({
    required this.id,
    required this.prompt,
    required this.hints,
    required this.choices,
    required this.answerId,
  });

  factory MultipleChoiceStep._fromJson(Map<String, Object?> m, String p) {
    final hints = _strings(m, 'hints', p);
    if (hints.isEmpty || hints.length > 3) {
      _fail('${p}hints', 'needs 1 to 3 hints');
    }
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
    );
  }

  final String id;
  final String prompt;
  final List<String> hints;
  final List<Choice> choices;
  final String answerId;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.minutes,
    required this.xp,
    required this.steps,
  });

  factory Lesson.fromJson(Object? json, {required String expectedId}) {
    final m = _map(json, expectedId);
    final id = _str(m, 'id', '');
    if (id != expectedId) _fail('id', '"$id" must be "$expectedId"');
    final minutes = _field<int>(m, 'minutes', '');
    if (minutes < 3 || minutes > 5) _fail('minutes', 'must be 3 to 5');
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
      minutes: minutes,
      xp: xp,
      steps: steps,
    );
  }

  final String id;
  final String title;
  final int minutes;
  final int xp;
  final List<LessonStep> steps;
}

class Chapter {
  const Chapter({
    required this.id,
    required this.title,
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
      description: _str(m, 'description', ''),
      miniProject: _str(m, 'miniProject', ''),
      lessons: lessons,
    );
  }

  final String id;
  final String title;
  final String description;
  final String miniProject;
  final List<Lesson> lessons;
}

class Course {
  Course(this.chapters);

  final List<Chapter> chapters;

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
  return Course(chapters);
}
