import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/reminder.dart' as reminders;
import '../logic/streak.dart';

const _key = 'progress_v2';
const _oldKey = 'completed_lessons_v1';

const _maxName = 50;

/// A name as the account takes it: at most 50 characters, counted like the
/// server does.
String cleanName(String name) =>
    String.fromCharCodes(name.trim().runes.take(_maxName)).trim();

/// One finished lesson. [completedAt] is UTC.
typedef LessonRecord = ({String lessonId, DateTime completedAt});

typedef _Saved = ({DateTime at, bool sent});
typedef _Activity =
    Map<(DateTime day, String lessonId), ({int goal, bool sent})>;

/// Everything in the saved file.
typedef _Data = ({
  String? owner,
  Map<String, _Saved> lessons,
  _Activity activity,
  int goal,
  bool goalSent,
  Map<String, bool> boxes,
  String? editorTheme,
  String name,
  bool nameSent,
  int? reminder,
  int best,
});

/// Finished lessons, the days they were done, the opened reward boxes and the
/// learner's settings on this device, and which of it the account does not have
/// yet. The screens read from here, never from the network.
class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs, this._now, [_Data? data])
    : _owner = data?.owner,
      _lessons = data?.lessons ?? {},
      _activity = data?.activity ?? {},
      _goal = data?.goal ?? 1,
      _goalSent = data?.goalSent ?? true,
      _boxes = data?.boxes ?? {},
      _editorTheme = data?.editorTheme,
      _name = data?.name ?? '',
      _nameSent = data?.nameSent ?? true,
      _reminder = data?.reminder,
      _best = data?.best ?? 0;

  static Future<ProgressStore> load({
    DateTime Function() now = DateTime.now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final at = now().toUtc();
      final old = prefs.getStringList(_oldKey);
      final store = ProgressStore._(prefs, now);
      if (old != null) {
        // No activity: this format did not say when a lesson was finished.
        store._lessons.addAll({
          for (final id in old) id: (at: at, sent: false),
        });
        await store._save();
        await prefs.remove(_oldKey);
      }
      return store;
    }
    try {
      return ProgressStore._(prefs, now, _parse(raw));
    } on FormatException catch (e) {
      debugPrint('Saved progress is unreadable: $e');
      await prefs.setString('${_key}_bad', raw);
      return ProgressStore._(prefs, now);
    }
  }

  static _Data _parse(String raw) {
    final json = jsonDecode(raw);
    if (json case {
      'owner': final String? owner,
      'lessons': final Map<String, Object?> rawLessons,
    }) {
      final lessons = {
        for (final MapEntry(:key, :value) in rawLessons.entries)
          key: switch (value) {
            {'at': final String at, 'sent': final bool sent} => (
              at: DateTime.parse(at).toUtc(),
              sent: sent,
            ),
            _ => throw FormatException('bad lesson "$key"'),
          },
      };
      // Saved before there were streaks: the finish times tell the days.
      if (!json.containsKey('activity')) {
        return (
          owner: owner,
          lessons: lessons,
          activity: {
            for (final MapEntry(:key, :value) in lessons.entries)
              (dayOf(value.at), key): (goal: 1, sent: false),
          },
          goal: 1,
          goalSent: true,
          boxes: {},
          editorTheme: null,
          name: '',
          nameSent: true,
          reminder: null,
          best: 0,
        );
      }
      if (json
          case {
            'activity': final List<Object?> activity,
            'goal': final int goal,
            'goalSent': final bool goalSent,
          }
          when isGoal(goal)) {
        return (
          owner: owner,
          lessons: lessons,
          activity: Map.fromEntries(activity.map(_parseActivity)),
          goal: goal,
          goalSent: goalSent,
          boxes: _parseBoxes(json['boxes']),
          editorTheme: switch (json['editorTheme']) {
            final String? theme => theme,
            _ => throw const FormatException('bad editor theme'),
          },
          // Missing in files from before there were names and reminders.
          name: switch (json['name'] ?? '') {
            final String name => name,
            _ => throw const FormatException('bad name'),
          },
          nameSent: json['nameSent'] != false,
          reminder: switch (json['reminder']) {
            null => null,
            final int minutes when minutes >= 0 && minutes < 24 * 60 => minutes,
            _ => throw const FormatException('bad reminder'),
          },
          best: switch (json['best'] ?? 0) {
            final int best when best >= 0 => best,
            _ => throw const FormatException('bad best streak'),
          },
        );
      }
    }
    throw const FormatException('bad progress file');
  }

  static MapEntry<(DateTime, String), ({int goal, bool sent})> _parseActivity(
    Object? row,
  ) => switch (row) {
    {
      'day': final String day,
      'lesson': final String lesson,
      'goal': final int goal,
      'sent': final bool sent,
    }
        when isGoal(goal) =>
      MapEntry((parseDay(day), lesson), (goal: goal, sent: sent)),
    _ => throw FormatException('bad activity $row'),
  };

  /// Missing in files from before there were reward boxes.
  static Map<String, bool> _parseBoxes(Object? json) => switch (json) {
    null => {},
    final Map<String, Object?> boxes => {
      for (final MapEntry(:key, :value) in boxes.entries)
        key: value is bool ? value : throw FormatException('bad box "$key"'),
    },
    _ => throw const FormatException('bad boxes'),
  };

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Map<String, _Saved> _lessons;
  final _Activity _activity;
  int _goal;
  bool _goalSent;

  /// Chapter ids of the opened boxes, and whether the account has them.
  final Map<String, bool> _boxes;
  String? _editorTheme;
  String _name;
  bool _nameSent;
  int? _reminder;

  /// The longest streak before the last [mergeActivity].
  int _best;
  String? _owner;

  /// The account this progress belongs to; null for a guest.
  String? get owner => _owner;

  Set<String> get done => Set.unmodifiable(_lessons.keys);

  bool isDone(String lessonId) => _lessons.containsKey(lessonId);

  List<LessonRecord> get unsent => [
    for (final MapEntry(:key, :value) in _lessons.entries)
      if (!value.sent) (lessonId: key, completedAt: value.at),
  ];

  List<Activity> get unsentActivity => [
    for (final MapEntry(key: (day, id), :value) in _activity.entries)
      if (!value.sent) (day: day, lessonId: id, goal: value.goal),
  ];

  /// How many lessons a day the learner aims for.
  int get goal => _goal;

  /// The goal the account does not have yet; null when it does.
  int? get unsentGoal => _goalSent ? null : _goal;

  DateTime get _today => dayOf(_now());

  /// Different lessons done today, repeats included.
  int get doneToday {
    final today = _today;
    return _activity.keys.where((key) => key.$1 == today).length;
  }

  bool get goalMet => doneToday >= _goal;

  Iterable<Activity> get _days => [
    for (final MapEntry(key: (day, id), :value) in _activity.entries)
      (day: day, lessonId: id, goal: value.goal),
  ];

  Streak get streak => streakOf(_days, _today);

  /// The longest streak ever, which never goes down on this device.
  int get bestStreak => max(_best, bestStreakOf(_days, _today));

  /// Rebuilds what depends on the date; the app may stay open past midnight.
  void refreshDay() => notifyListeners();

  /// Records the lesson for today. Repeating one keeps its first finish time.
  Future<void> markDone(String lessonId) async {
    final now = _now();
    final today = (dayOf(now), lessonId);
    if (isDone(lessonId) && _activity.containsKey(today)) return;
    _lessons.putIfAbsent(lessonId, () => (at: now.toUtc(), sent: false));
    _activity.putIfAbsent(today, () => (goal: _goal, sent: false));
    await _changed();
  }

  Future<void> setGoal(int goal) async {
    if (goal == _goal) return;
    _changeGoal(goal);
    _goalSent = false;
    await _changed();
  }

  /// A lower goal also counts for what was done today.
  void _changeGoal(int goal) {
    _goal = goal;
    final today = _today;
    _activity.updateAll(
      (key, saved) => key.$1 == today && saved.goal > goal
          ? (goal: goal, sent: false)
          : saved,
    );
  }

  /// Ties the progress to an account. A guest's progress moves along; another
  /// account's progress is dropped.
  Future<void> adopt(String userId) async {
    if (_owner == userId) return;
    if (_owner != null) _reset();
    _owner = userId;
    await _changed();
  }

  Future<void> markSent(Iterable<String> lessonIds) async {
    var changed = false;
    for (final id in lessonIds) {
      final saved = _lessons[id];
      if (saved == null || saved.sent) continue;
      _lessons[id] = (at: saved.at, sent: true);
      changed = true;
    }
    if (changed) await _changed();
  }

  /// Adds lessons the account has and this device does not.
  Future<void> mergeRemote(List<LessonRecord> rows) async {
    final before = _lessons.length;
    for (final row in rows) {
      _lessons.putIfAbsent(
        row.lessonId,
        () => (at: row.completedAt, sent: true),
      );
    }
    if (_lessons.length != before) await _changed();
  }

  Future<void> markActivitySent(Iterable<Activity> rows) async {
    var changed = false;
    for (final row in rows) {
      final key = (row.day, row.lessonId);
      // Lowering the goal meanwhile makes it unsent again.
      if (_activity[key] != (goal: row.goal, sent: false)) continue;
      _activity[key] = (goal: row.goal, sent: true);
      changed = true;
    }
    if (changed) await _changed();
  }

  /// Joins the account's days with the ones here. The lowest goal counts, and
  /// for today that includes a goal the account does not have yet.
  Future<void> mergeActivity(List<Activity> rows) async {
    // An older day moves the freezes, which can shorten a streak already shown.
    _best = bestStreak;
    final today = _today;
    var changed = false;
    for (final row in rows) {
      final key = (row.day, row.lessonId);
      final here = _activity[key];
      final lowest = [
        row.goal,
        ?here?.goal,
        if (!_goalSent && row.day == today) _goal,
      ].reduce(min);
      final merged = (goal: lowest, sent: lowest == row.goal);
      if (merged == here) continue;
      _activity[key] = merged;
      changed = true;
    }
    if (changed) await _changed();
  }

  Future<void> markGoalSent(int goal) async {
    if (unsentGoal != goal) return;
    _goalSent = true;
    await _changed();
  }

  /// Takes over the account's goal, unless it was changed here since.
  Future<void> mergeGoal(int goal) async {
    if (!_goalSent || goal == _goal) return;
    _changeGoal(goal);
    await _changed();
  }

  /// Chapters whose reward box was opened.
  Set<String> get openedBoxes => Set.unmodifiable(_boxes.keys);

  List<String> get unsentBoxes => [
    for (final MapEntry(:key, :value) in _boxes.entries)
      if (!value) key,
  ];

  Future<void> openBox(String chapterId) async {
    if (_boxes.containsKey(chapterId)) return;
    _boxes[chapterId] = false;
    await _changed();
  }

  /// Takes over what the account has, which includes what was just sent.
  Future<void> mergeBoxes(Iterable<String> chapterIds) async {
    final news = chapterIds.where((id) => _boxes[id] != true).toList();
    if (news.isEmpty) return;
    _boxes.addAll({for (final id in news) id: true});
    await _changed();
  }

  /// The chapter whose editor theme is in use; null for the standard one.
  /// Kept on this device only.
  String? get editorTheme => _editorTheme;

  Future<void> setEditorTheme(String? chapterId) async {
    if (chapterId == _editorTheme) return;
    _editorTheme = chapterId;
    await _changed();
  }

  /// What to call the learner; empty when they gave no name.
  String get name => _name;

  /// The name the account does not have yet; null when it does.
  String? get unsentName => _nameSent ? null : _name;

  Future<void> setName(String name) async {
    final clean = cleanName(name);
    if (clean == _name) return;
    _name = clean;
    _nameSent = false;
    await _changed();
  }

  Future<void> markNameSent(String name) async {
    if (unsentName != name) return;
    _nameSent = true;
    await _changed();
  }

  /// Takes over the account's name, unless it was changed here since.
  Future<void> mergeName(String name) async {
    if (!_nameSent || name == _name) return;
    _name = name;
    await _changed();
  }

  /// When to remind, in minutes from midnight; null when it is off. Kept on
  /// this device only.
  int? get reminder => _reminder;

  List<DateTime> get reminderTimes => switch (_reminder) {
    null => const [],
    final minutes => reminders.reminderTimes(_now(), minutes, goalMet: goalMet),
  };

  Future<void> setReminder(int? minutes) async {
    if (minutes == _reminder) return;
    _reminder = minutes;
    await _changed();
  }

  void _reset() {
    _lessons.clear();
    _activity.clear();
    _goal = 1;
    _goalSent = true;
    _boxes.clear();
    _editorTheme = null;
    _name = '';
    _nameSent = true;
    _reminder = null;
    _best = 0;
  }

  Future<void> clear() async {
    _reset();
    _owner = null;
    await _changed();
  }

  Future<void> _changed() {
    notifyListeners();
    return _save();
  }

  Future<void> _save() => _prefs.setString(
    _key,
    jsonEncode({
      'owner': _owner,
      'lessons': {
        for (final MapEntry(:key, :value) in _lessons.entries)
          key: {'at': value.at.toIso8601String(), 'sent': value.sent},
      },
      'activity': [
        for (final MapEntry(key: (day, id), :value) in _activity.entries)
          {
            'day': formatDay(day),
            'lesson': id,
            'goal': value.goal,
            'sent': value.sent,
          },
      ],
      'goal': _goal,
      'goalSent': _goalSent,
      'boxes': _boxes,
      'editorTheme': _editorTheme,
      'name': _name,
      'nameSent': _nameSent,
      'reminder': _reminder,
      'best': _best,
    }),
  );
}
