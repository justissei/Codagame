import 'dart:async';

import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';

/// An account server in memory. The code is always 123456 and the user id is
/// the part of the email before the @.
class FakeBackend implements Backend {
  FakeBackend({this.userId});

  @override
  String? userId;

  @override
  String? get email => userId == null ? null : '$userId@example.com';

  final Map<String, Map<String, LessonRecord>> rows = {};
  final Map<String, int> xp = {};
  final List<String> codesSentTo = [];
  int saves = 0;
  int fetches = 0;

  /// Thrown by every call that needs the network.
  BackendError? failWith;

  /// While set, the call waits for it.
  Completer<void>? holdCode;
  Completer<void>? holdSave;
  Completer<void>? holdFetch;

  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get authChanges => _changes.stream;

  void endSession() {
    userId = null;
    _changes.add(null);
  }

  void _network() {
    if (failWith case final error?) throw BackendException(error);
  }

  @override
  Future<void> sendCode(String email) async {
    await holdCode?.future;
    _network();
    codesSentTo.add(email);
  }

  @override
  Future<void> verifyCode(String email, String code) async {
    _network();
    if (code != '123456') throw const BackendException(BackendError.wrongCode);
    userId = email.split('@').first;
    _changes.add(null);
  }

  @override
  Future<void> signOut() async => endSession();

  @override
  Future<void> saveProgress(
    String userId,
    List<LessonRecord> rows,
    int Function(String lessonId) xpOf,
  ) async {
    saves++;
    await holdSave?.future;
    _network();
    for (final row in rows) {
      this.rows.putIfAbsent(userId, () => {}).putIfAbsent(row.lessonId, () {
        xp[row.lessonId] = xpOf(row.lessonId);
        return row;
      });
    }
  }

  @override
  Future<List<LessonRecord>> fetchProgress(String userId) async {
    fetches++;
    final now = [...?rows[userId]?.values];
    await holdFetch?.future;
    _network();
    return now;
  }
}
