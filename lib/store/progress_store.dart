import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'progress_v2';
const _oldKey = 'completed_lessons_v1';

/// One finished lesson. [completedAt] is UTC.
typedef LessonRecord = ({String lessonId, DateTime completedAt});

typedef _Saved = ({DateTime at, bool sent});

/// Finished lessons on this device, and which of them the account does not
/// have yet. The screens read from here, never from the network.
class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs, this._now, this._owner, this._lessons);

  static Future<ProgressStore> load({
    DateTime Function() now = DateTime.now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final at = now().toUtc();
      final old = prefs.getStringList(_oldKey);
      final store = ProgressStore._(prefs, now, null, {
        for (final id in old ?? const <String>[]) id: (at: at, sent: false),
      });
      if (old != null) {
        await store._save();
        await prefs.remove(_oldKey);
      }
      return store;
    }
    try {
      final (owner, lessons) = _parse(raw);
      return ProgressStore._(prefs, now, owner, lessons);
    } on FormatException catch (e) {
      debugPrint('Saved progress is unreadable: $e');
      await prefs.setString('${_key}_bad', raw);
      return ProgressStore._(prefs, now, null, {});
    }
  }

  static (String?, Map<String, _Saved>) _parse(String raw) {
    if (jsonDecode(raw) case {
      'owner': final String? owner,
      'lessons': final Map<String, Object?> lessons,
    }) {
      return (
        owner,
        {
          for (final MapEntry(:key, :value) in lessons.entries)
            key: switch (value) {
              {'at': final String at, 'sent': final bool sent} => (
                at: DateTime.parse(at).toUtc(),
                sent: sent,
              ),
              _ => throw FormatException('bad lesson "$key"'),
            },
        },
      );
    }
    throw const FormatException('bad progress file');
  }

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Map<String, _Saved> _lessons;
  String? _owner;

  /// The account this progress belongs to; null for a guest.
  String? get owner => _owner;

  Set<String> get done => Set.unmodifiable(_lessons.keys);

  bool isDone(String lessonId) => _lessons.containsKey(lessonId);

  List<LessonRecord> get unsent => [
    for (final MapEntry(:key, :value) in _lessons.entries)
      if (!value.sent) (lessonId: key, completedAt: value.at),
  ];

  Future<void> markDone(String lessonId) async {
    if (isDone(lessonId)) return;
    _lessons[lessonId] = (at: _now().toUtc(), sent: false);
    await _changed();
  }

  /// Ties the progress to an account. A guest's lessons move along; another
  /// account's lessons are dropped.
  Future<void> adopt(String userId) async {
    if (_owner == userId) return;
    if (_owner != null) _lessons.clear();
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

  Future<void> clear() async {
    _lessons.clear();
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
    }),
  );
}
