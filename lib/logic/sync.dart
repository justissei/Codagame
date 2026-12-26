import 'dart:async';

import 'package:flutter/foundation.dart';

import '../store/progress_store.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import 'shop.dart';

/// The learner's account on this device, and the traffic between the progress
/// saved here and the server.
class AccountSync extends ChangeNotifier {
  AccountSync(this._progress, {this._backend, required this._xpOf}) {
    _progress.addListener(_progressChanged);
    _authChanges = _backend?.authChanges.listen((_) => notifyListeners());
  }

  final ProgressStore _progress;
  final Backend? _backend;
  final int Function(String lessonId) _xpOf;
  StreamSubscription<void>? _authChanges;
  Future<void>? _running;
  bool _again = false;
  bool _failed = false;

  /// Whether this build knows an account server at all.
  bool get available => _backend != null;

  bool get signedIn => available && _progress.owner != null;

  /// The progress belongs to an account, but its session is gone.
  bool get sessionEnded => signedIn && _backend!.userId != _progress.owner;

  String? get email => _backend?.email;

  /// Whose session is open here; null for a guest or an ended session.
  String? get user => signedIn && !sessionEnded ? _progress.owner : null;

  ForumBackend? get forum => _backend?.forum;

  final _synced = StreamController<void>.broadcast();

  /// Fires after every sync that the server answered.
  Stream<void> get synced => _synced.stream;

  /// Whether the last sync failed.
  bool get failed => _failed;

  /// Lessons the account does not have yet, or not on every day.
  int get unsent => {
    for (final row in _progress.unsent) row.lessonId,
    for (final row in _progress.unsentActivity) row.lessonId,
  }.length;

  /// The unsent work that would take effort to do again, in words; null when
  /// there is none. A goal, name or profile is quickly set again, a box
  /// opened again.
  String? get unsentWork {
    final lessons = unsent, exams = _progress.unsentSkips.length;
    return lessons + exams == 0
        ? null
        : [
            if (lessons > 0) '$lessons pelajaran',
            if (exams > 0) '$exams kelulusan ujian',
          ].join(' dan ');
  }

  bool get _hasUnsent =>
      unsentWork != null ||
      _progress.unsentGoal != null ||
      _progress.unsentName != null ||
      !_progress.photoSent ||
      !_progress.frameSent ||
      !_progress.aboutSent ||
      _progress.unsentRewards.isNotEmpty;

  void _progressChanged() {
    if (_hasUnsent) unawaited(sync());
    notifyListeners();
  }

  /// Sends what the account lacks, then adds what this device lacks. Never
  /// throws. A call during a sync makes it run once more.
  Future<void> sync() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _syncUntilDone().whenComplete(() => _running = null);
  }

  Future<void> _syncUntilDone() async {
    var ok = true;
    do {
      _again = false;
      ok = await _syncOnce();
    } while (_again && ok);
  }

  /// False when the server could not be reached or refused.
  Future<bool> _syncOnce() async {
    final backend = _backend;
    final user = _progress.owner;
    if (backend == null || user == null || backend.userId != user) return true;
    try {
      final rows = _progress.unsent;
      if (rows.isNotEmpty) {
        await backend.saveProgress(user, rows, _xpOf);
        // Signing out or switching accounts during any wait makes the rest
        // stale.
        if (_progress.owner != user) return true;
        await _progress.markSent([for (final row in rows) row.lessonId]);
      }
      // Read before sending, so a lower goal from another device is kept.
      final remoteActivity = await backend.fetchActivity(user);
      if (_progress.owner != user) return true;
      await _progress.mergeActivity(remoteActivity);
      if (_progress.owner != user) return true;
      final activity = _progress.unsentActivity;
      if (activity.isNotEmpty) {
        await backend.saveActivity(user, activity);
        if (_progress.owner != user) return true;
        await _progress.markActivitySent(activity);
        if (_progress.owner != user) return true;
      }
      // The server pays while it takes in the lessons and days above.
      final coins = await backend.fetchCoins(user);
      if (_progress.owner != user) return true;
      await _progress.mergeCoins(coins);
      if (_progress.owner != user) return true;
      if (_progress.unsentGoal case final goal?) {
        await backend.saveGoal(user, goal);
        if (_progress.owner != user) return true;
        await _progress.markGoalSent(goal);
        if (_progress.owner != user) return true;
      }
      if (_progress.unsentName case final name?) {
        await backend.saveName(user, name);
        if (_progress.owner != user) return true;
        await _progress.markNameSent(name);
        if (_progress.owner != user) return true;
      }
      if (!_progress.photoSent) {
        final photo = _progress.photo;
        await backend.savePhoto(user, photo);
        if (_progress.owner != user) return true;
        await _progress.markPhotoSent(photo);
        if (_progress.owner != user) return true;
      }
      if (!_progress.frameSent) {
        final frame = _progress.frame;
        await backend.saveFrame(user, frame);
        if (_progress.owner != user) return true;
        await _progress.markFrameSent(frame);
        if (_progress.owner != user) return true;
      }
      if (!_progress.aboutSent) {
        final about = _progress.about;
        await backend.saveAbout(user, about);
        if (_progress.owner != user) return true;
        await _progress.markAboutSent(about);
        if (_progress.owner != user) return true;
      }
      final rewards = _progress.unsentRewards;
      if (rewards.isNotEmpty) {
        await backend.saveRewards(user, rewards);
        if (_progress.owner != user) return true;
        await _progress.mergeRewards(rewards);
      }
      final skips = _progress.unsentSkips;
      if (skips.isNotEmpty) {
        await backend.saveSkips(user, skips);
        if (_progress.owner != user) return true;
        await _progress.mergeSkips(skips);
      }
      final remote = await backend.fetchProgress(user);
      if (_progress.owner != user) return true;
      await _progress.mergeRemote(remote);
      final profile = await backend.fetchProfile(user);
      if (_progress.owner != user) return true;
      if (profile != null) {
        await _progress.mergeGoal(profile.goal);
        if (_progress.owner != user) return true;
        await _progress.mergeName(profile.name);
        if (_progress.owner != user) return true;
        await _progress.mergePhoto(profile.photo);
        if (_progress.owner != user) return true;
        await _progress.mergeFrame(profile.frame);
        if (_progress.owner != user) return true;
        await _progress.mergeAbout(profile.about);
      }
      final remoteRewards = await backend.fetchRewards(user);
      if (_progress.owner != user) return true;
      await _progress.mergeRewards(remoteRewards);
      final remoteSkips = await backend.fetchSkips(user);
      if (_progress.owner != user) return true;
      await _progress.mergeSkips(remoteSkips);
      _setFailed(false);
      if (!_synced.isClosed) _synced.add(null);
      return true;
    } on BackendException catch (e) {
      debugPrint('Sync failed: $e');
      if (_progress.owner != user) return true;
      _setFailed(true);
      return false;
    }
  }

  void _setFailed(bool value) {
    if (_failed == value) return;
    _failed = value;
    notifyListeners();
  }

  Future<void> sendCode(String email) => _backend!.sendCode(email);

  /// Signs in and takes this device's progress along. False when the learner
  /// chose to keep another account's unsent lessons instead.
  Future<bool> verifyCode(
    String email,
    String code, {
    required Future<bool> Function(String unsent) confirmDiscard,
  }) async {
    await _backend!.verifyCode(email, code);
    return _enter(confirmDiscard);
  }

  /// Like [verifyCode], with the account's password.
  Future<bool> signInWithPassword(
    String email,
    String password, {
    required Future<bool> Function(String unsent) confirmDiscard,
  }) async {
    await _backend!.signInWithPassword(email, password);
    return _enter(confirmDiscard);
  }

  Future<bool> _enter(
    Future<bool> Function(String unsent) confirmDiscard,
  ) async {
    final backend = _backend!;
    final user = backend.userId!;
    final switching = _progress.owner != null && _progress.owner != user;
    final work = unsentWork;
    if (switching && work != null && !await confirmDiscard(work)) {
      await backend.signOut();
      return false;
    }
    await _progress.adopt(user);
    unawaited(sync());
    return true;
  }

  bool get hasPassword => _backend?.hasPassword ?? false;

  Future<void> confirmCode(String code) => _backend!.confirmCode(code);

  Future<void> setPassword(String password) => _backend!.setPassword(password);

  Future<void> changeEmail(String newEmail) => _backend!.changeEmail(newEmail);

  Future<void> confirmEmailChange(String address, String code) =>
      _backend!.confirmEmailChange(address, code);

  Future<void> sendReport(Report report) => _backend!.sendReport(report);

  /// Throws a [BackendException] when it was not bought, or when the answer got
  /// lost; trying again never pays twice.
  Future<void> buy(ShopItem item) async {
    final user = _progress.owner!;
    await _backend!.buy(item.id, item.price);
    // What the server took in, without asking it again.
    if (_progress.owner != user) return;
    await _progress.mergeCoins([
      (kind: 'purchase', ref: item.id, amount: -item.price),
    ]);
  }

  /// Signs out and removes the account's progress from this device. False when
  /// some of it could not be sent first; nothing has changed then.
  Future<bool> signOut({bool discardUnsent = false}) async {
    if (!discardUnsent && _hasUnsent) {
      await sync();
      if (unsentWork != null) return false;
    }
    await _progress.clear();
    _setFailed(false);
    await _backend!.signOut();
    return true;
  }

  @override
  void dispose() {
    _progress.removeListener(_progressChanged);
    unawaited(_authChanges?.cancel());
    unawaited(_synced.close());
    super.dispose();
  }
}
