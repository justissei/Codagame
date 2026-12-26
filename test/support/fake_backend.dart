import 'dart:async';

import 'package:kodelima/logic/streak.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';

import 'fake_forum.dart';

/// An account server in memory. The code is always 123456 and the user id is
/// the part of the email before the @.
class FakeBackend implements Backend {
  FakeBackend({this.userId});

  @override
  String? userId;

  @override
  late final FakeForum forum = FakeForum(_network);

  String? _email;

  @override
  String? get email => userId == null ? null : _email ?? '$userId@example.com';
  set email(String? value) => _email = value;

  final Map<String, Map<String, LessonRecord>> rows = {};
  final Map<String, Map<(DateTime, String), int>> activity = {};
  final Map<String, int> goals = {};
  final Map<String, String> names = {};
  final photos = <String, String?>{};
  final frames = <String, String?>{};
  final abouts = <String, About>{};
  final Map<String, Map<(String kind, String ref), int>> coins = {};
  final Map<String, Map<String, DateTime>> rewards = {};
  final Map<String, Map<String, DateTime>> skips = {};
  final Map<String, int> xp = {};
  final List<Report> reports = [];
  final Map<String, String> passwords = {};
  final List<String> codesSentTo = [];
  final List<String> changesSentTo = [];
  final Set<String> _confirmed = {};

  /// The next email change request is handled, but its answer gets lost.
  bool loseAnswer = false;

  void _answer() {
    if (!loseAnswer) return;
    loseAnswer = false;
    throw const BackendException(BackendError.offline);
  }

  int saves = 0;
  int fetches = 0;

  /// Thrown by every call that needs the network.
  BackendError? failWith;

  /// While set, the call waits for it.
  Completer<void>? holdCode;
  Completer<void>? holdSave;
  Completer<void>? holdFetch;
  Completer<void>? holdActivity;
  Completer<void>? holdGoal;
  Completer<void>? holdName;
  Completer<void>? holdRewards;
  Completer<void>? holdReport;
  Completer<void>? holdBuy;

  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get authChanges => _changes.stream;

  void endSession() {
    userId = _email = null;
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
  Future<void> signInWithPassword(String email, String password) async {
    _network();
    if (passwords[email] != password) {
      throw const BackendException(BackendError.wrongPassword);
    }
    userId = email.split('@').first;
    _changes.add(null);
  }

  @override
  Future<void> confirmCode(String code) => verifyCode(email!, code);

  @override
  bool get hasPassword => passwords.containsKey(email);

  @override
  Future<void> setPassword(String password) async {
    _network();
    if (password == '12345678') {
      throw const BackendException(BackendError.weakPassword);
    }
    passwords[email!] = password;
    _changes.add(null);
  }

  @override
  Future<void> changeEmail(String newEmail) async {
    _network();
    changesSentTo.add(newEmail);
    _confirmed.clear();
    _answer();
  }

  @override
  Future<void> confirmEmailChange(String address, String code) async {
    _network();
    if (code != '123456') throw const BackendException(BackendError.wrongCode);
    // Like the server: each code works once, in either order.
    if ((address != email && address != changesSentTo.last) ||
        !_confirmed.add(address)) {
      throw const BackendException(BackendError.wrongCode);
    }
    if (_confirmed.length == 2) {
      email = changesSentTo.last;
      _changes.add(null);
    }
    _answer();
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
        _pay(userId, 'lesson', row.lessonId, 12);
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

  @override
  Future<void> saveActivity(String userId, List<Activity> rows) async {
    await holdActivity?.future;
    _network();
    for (final row in rows) {
      activity.putIfAbsent(userId, () => {})[(row.day, row.lessonId)] =
          row.goal;
      final day = activity[userId]!.keys.where((k) => k.$1 == row.day);
      if (day.length >= row.goal) _pay(userId, 'goal', formatDay(row.day), 5);
    }
  }

  @override
  Future<List<Activity>> fetchActivity(String userId) async {
    _network();
    return [
      for (final MapEntry(key: (day, id), value: goal)
          in (activity[userId] ?? {}).entries)
        (day: day, lessonId: id, goal: goal),
    ];
  }

  @override
  Future<void> saveGoal(String userId, int goal) async {
    await holdGoal?.future;
    _network();
    goals[userId] = goal;
  }

  @override
  Future<void> saveName(String userId, String name) async {
    await holdName?.future;
    _network();
    names[userId] = name;
  }

  @override
  Future<void> savePhoto(String userId, String? photo) async {
    _network();
    photos[userId] = photo;
  }

  @override
  Future<void> saveFrame(String userId, String? frame) async {
    _network();
    frames[userId] = frame;
  }

  @override
  Future<void> saveAbout(String userId, About about) async {
    _network();
    abouts[userId] = about;
  }

  void _pay(String userId, String kind, String ref, int amount) => coins
      .putIfAbsent(userId, () => {})
      .putIfAbsent((kind, ref), () => amount);

  @override
  Future<List<CoinEntry>> fetchCoins(String userId) async {
    _network();
    return [
      for (final MapEntry(key: (kind, ref), :value)
          in (coins[userId] ?? {}).entries)
        (kind: kind, ref: ref, amount: value),
    ];
  }

  @override
  Future<void> buy(String itemId, int price) async {
    await holdBuy?.future;
    _network();
    final mine = coins[userId] ?? {};
    if (mine.containsKey(('purchase', itemId))) return;
    if (mine.values.fold(0, (a, b) => a + b) < price) {
      throw const BackendException(BackendError.tooFewCoins);
    }
    _pay(userId!, 'purchase', itemId, -price);
    _answer();
  }

  @override
  Future<Profile?> fetchProfile(String userId) async {
    _network();
    final goal = goals[userId], name = names[userId];
    return goal == null &&
            name == null &&
            !photos.containsKey(userId) &&
            !frames.containsKey(userId) &&
            !abouts.containsKey(userId)
        ? null
        : (
            goal: goal ?? 1,
            name: name ?? '',
            photo: photos[userId],
            frame: frames[userId],
            about: abouts[userId] ?? noAbout,
          );
  }

  @override
  Future<void> saveRewards(String userId, List<EarnedReward> rows) async {
    await holdRewards?.future;
    _network();
    for (final row in rows) {
      rewards.putIfAbsent(userId, () => {}).putIfAbsent(row.id, () => row.at);
    }
  }

  @override
  Future<void> saveSkips(String userId, List<ClassSkip> rows) async {
    _network();
    for (final row in rows) {
      skips
          .putIfAbsent(userId, () => {})
          .putIfAbsent(row.classId, () => row.at);
    }
  }

  @override
  Future<List<ClassSkip>> fetchSkips(String userId) async {
    _network();
    return [
      for (final MapEntry(:key, :value) in (skips[userId] ?? {}).entries)
        (classId: key, at: value),
    ];
  }

  @override
  Future<void> sendReport(Report report) async {
    await holdReport?.future;
    _network();
    reports.add(report);
  }

  @override
  Future<List<EarnedReward>> fetchRewards(String userId) async {
    _network();
    return [
      for (final MapEntry(:key, :value) in (rewards[userId] ?? {}).entries)
        (id: key, at: value),
    ];
  }
}
