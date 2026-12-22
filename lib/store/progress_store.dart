import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'completed_lessons_v1';

/// Finished lesson ids, kept on this device.
// M4: guest progress here is merged into Supabase lesson_progress on login;
// this store becomes the offline queue; migrate the key if its format changes.
class ProgressStore extends ChangeNotifier {
  ProgressStore(this._prefs) : _done = {...?_prefs.getStringList(_key)};

  static Future<ProgressStore> load() async =>
      ProgressStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  final Set<String> _done;

  Set<String> get done => Set.unmodifiable(_done);

  bool isDone(String lessonId) => _done.contains(lessonId);

  Future<void> markDone(String lessonId) async {
    if (!_done.add(lessonId)) return;
    notifyListeners();
    await _prefs.setStringList(_key, _done.toList());
  }
}
