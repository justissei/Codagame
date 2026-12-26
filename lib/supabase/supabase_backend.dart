import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/streak.dart';
import '../store/progress_store.dart';
import 'backend.dart';
import 'supabase_forum.dart';

const _limit = Duration(seconds: 15);

/// Longer for signing in: giving up does not cancel the request, and a code
/// that reached the server is used up.
const _signInLimit = Duration(seconds: 60);

/// Opens the account server, or null when this build has no keys for it (see
/// `.env.example`). Only reads the saved session; needs no connection.
Future<Backend?> connectBackend({
  String url = const String.fromEnvironment('SUPABASE_URL'),
  String key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
}) async {
  if (url.isEmpty || key.isEmpty) return null;
  final supabase = await Supabase.initialize(
    url: url,
    publishableKey: key,
    // Signing in uses codes only, so nothing has to read the address bar,
    // which belongs to the app's own routes.
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
  );
  return SupabaseBackend(supabase.client);
}

class SupabaseBackend implements Backend {
  SupabaseBackend(this._client);

  final SupabaseClient _client;

  @override
  late final forum = SupabaseForum(_client, _call);

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  String? get email => _client.auth.currentUser?.email;

  // Refresh errors arrive on this stream too; the next request reports them.
  @override
  Stream<void> get authChanges =>
      _client.auth.onAuthStateChange.map<void>((_) {}).handleError((_) {});

  @override
  Future<void> sendCode(String email) => _call(
    () => _client.auth.signInWithOtp(email: email),
    limit: _signInLimit,
  );

  @override
  Future<void> verifyCode(String email, String code) async {
    try {
      await _call(
        () => _client.auth.verifyOTP(
          email: email,
          token: code,
          type: OtpType.email,
        ),
        limit: _signInLimit,
      );
    } on BackendException {
      // An earlier try may have signed in after its answer came too late.
      if (this.email != email) rethrow;
    }
  }

  // Unlike [verifyCode], a refused code never counts here: that this email is
  // signed in proves nothing.
  @override
  Future<void> confirmCode(String code) => _call(
    () =>
        _client.auth.verifyOTP(email: email, token: code, type: OtpType.email),
    limit: _signInLimit,
  );

  @override
  Future<void> signInWithPassword(String email, String password) async {
    await _call(
      () => _client.auth.signInWithPassword(email: email, password: password),
      limit: _signInLimit,
    );
    // Set before the account kept a note of it.
    if (!hasPassword) unawaited(_notePassword());
  }

  /// The server never says whether an account has a password.
  static const _passwordNote = {'has_password': true};

  @override
  bool get hasPassword =>
      _client.auth.currentUser?.userMetadata?['has_password'] == true;

  /// Only changes the name of a button, so failing is fine.
  Future<void> _notePassword() async {
    try {
      await _call(
        () => _client.auth.updateUser(UserAttributes(data: _passwordNote)),
      );
    } on BackendException catch (e) {
      debugPrint('The password was not noted: $e');
    }
  }

  @override
  Future<void> setPassword(String password) async {
    try {
      await _call(
        () => _client.auth.updateUser(
          UserAttributes(password: password, data: _passwordNote),
        ),
        limit: _signInLimit,
      );
    } on BackendException catch (e) {
      // Already set, perhaps by an earlier try whose answer got lost.
      if (e.cause case AuthException(code: 'same_password')) {
        return hasPassword ? null : await _notePassword();
      }
      rethrow;
    }
  }

  @override
  Future<void> changeEmail(String newEmail) => _call(
    () => _client.auth.updateUser(UserAttributes(email: newEmail)),
    limit: _signInLimit,
  );

  @override
  Future<void> confirmEmailChange(String address, String code) async {
    final before = email;
    try {
      await _call(
        () => _client.auth.verifyOTP(
          email: address,
          token: code,
          type: OtpType.emailChange,
        ),
        limit: _signInLimit,
      );
    } on BackendException {
      // As in [verifyCode]: an earlier try may have changed it already.
      if (before == address || email != address) rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _call(_client.auth.signOut);
    } on BackendException catch (e) {
      // The session is already gone from this device by now.
      debugPrint('Sign out did not reach the server: $e');
    }
  }

  @override
  Future<void> saveProgress(
    String userId,
    List<LessonRecord> rows,
    int Function(String lessonId) xpOf,
  ) => _call(() async {
    await _ensureProfile(userId);
    await _client.from('lesson_progress').upsert([
      for (final row in rows)
        {
          'user_id': userId,
          'lesson_id': row.lessonId,
          'completed_at': row.completedAt.toIso8601String(),
          'xp': xpOf(row.lessonId),
        },
    ], ignoreDuplicates: true);
  });

  @override
  Future<List<LessonRecord>> fetchProgress(String userId) => _call(() async {
    final rows = await _client
        .from('lesson_progress')
        .select('lesson_id, completed_at')
        .eq('user_id', userId);
    return rows.map(parseProgressRow).toList();
  });

  @override
  Future<void> saveActivity(String userId, List<Activity> rows) =>
      _call(() async {
        await _ensureProfile(userId);
        await _client.from('lesson_activity').upsert([
          for (final row in rows)
            {
              'user_id': userId,
              'day': formatDay(row.day),
              'lesson_id': row.lessonId,
              'goal': row.goal,
            },
        ]);
      });

  @override
  Future<List<Activity>> fetchActivity(String userId) => _call(() async {
    final all = <Activity>[];
    while (true) {
      final rows = await _client
          .from('lesson_activity')
          .select('day, lesson_id, goal')
          .eq('user_id', userId)
          .order('day', ascending: true)
          .order('lesson_id', ascending: true)
          .range(all.length, all.length + _page - 1);
      all.addAll(rows.map(parseActivityRow));
      if (rows.length < _page) return all;
    }
  });

  /// The server answers with at most this many rows at a time.
  static const _page = 1000;

  @override
  Future<void> saveGoal(String userId, int goal) =>
      _saveProfile(userId, {'daily_goal_lessons': goal});

  @override
  Future<void> saveName(String userId, String name) =>
      _saveProfile(userId, {'display_name': name.isEmpty ? null : name});

  @override
  Future<void> savePhoto(String userId, String? photo) =>
      _saveProfile(userId, {'photo': photo});

  @override
  Future<void> saveFrame(String userId, String? frame) =>
      _saveProfile(userId, {'frame': frame});

  @override
  Future<void> saveAbout(String userId, About about) => _saveProfile(userId, {
    'role': about.role,
    'bio': about.bio,
    'stickers': about.stickers,
  });

  Future<void> _saveProfile(String userId, Map<String, Object?> change) =>
      _call(() async {
        await _ensureProfile(userId);
        await _client.from('profiles').update(change).eq('id', userId);
      });

  @override
  Future<Profile?> fetchProfile(String userId) => _call(() async {
    final row = await _client
        .from('profiles')
        .select(
          'daily_goal_lessons, display_name, photo, frame, role, bio, stickers',
        )
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : parseProfileRow(row);
  });

  @override
  Future<void> saveRewards(String userId, List<EarnedReward> rows) =>
      _call(() async {
        await _ensureProfile(userId);
        await _client.from('rewards').upsert([
          for (final row in rows)
            {
              'user_id': userId,
              'reward_id': row.id,
              'earned_at': row.at.toIso8601String(),
            },
        ], ignoreDuplicates: true);
      });

  @override
  Future<List<EarnedReward>> fetchRewards(String userId) => _call(() async {
    final rows = await _client
        .from('rewards')
        .select('reward_id, earned_at')
        .eq('user_id', userId);
    return rows.map(parseRewardRow).toList();
  });

  @override
  Future<void> saveSkips(String userId, List<ClassSkip> rows) =>
      _call(() async {
        await _ensureProfile(userId);
        await _client.from('class_skips').upsert([
          for (final row in rows)
            {
              'user_id': userId,
              'class_id': row.classId,
              'passed_at': row.at.toIso8601String(),
            },
        ], ignoreDuplicates: true);
      });

  @override
  Future<List<ClassSkip>> fetchSkips(String userId) => _call(() async {
    final rows = await _client
        .from('class_skips')
        .select('class_id, passed_at')
        .eq('user_id', userId);
    return rows.map(parseSkipRow).toList();
  });

  @override
  Future<List<CoinEntry>> fetchCoins(String userId) => _call(() async {
    final all = <CoinEntry>[];
    while (true) {
      final rows = await _client
          .from('coin_entries')
          .select('kind, ref, amount')
          .eq('user_id', userId)
          .order('kind', ascending: true)
          .order('ref', ascending: true)
          .range(all.length, all.length + _page - 1);
      all.addAll(rows.map(parseCoinRow));
      if (rows.length < _page) return all;
    }
  });

  @override
  Future<void> buy(String itemId, int price) => _call(
    () => _client.rpc<void>(
      'buy_item',
      params: {'item': itemId, 'expected': price},
    ),
  );

  @override
  Future<void> sendReport(Report report) => _call(() async {
    final user = userId;
    if (user != null) await _ensureProfile(user);
    // Learners may not read reports, so the new row is not asked back.
    await _client.from('error_reports').insert({
      'user_id': user,
      'lesson_id': report.lessonId,
      'exercise_id': report.exerciseId,
      'reason': report.reason.name,
      'message': report.message.isEmpty ? null : _clip(report.message, 1000),
      'answer': report.answer == null ? null : _clip(report.answer!, 4000),
    });
  });

  /// The table refuses longer text and NUL. Runes keep an emoji whole.
  static String _clip(String s, int max) =>
      String.fromCharCodes(s.replaceAll('\u0000', '').runes.take(max));

  Future<void> _ensureProfile(String userId) =>
      _client.from('profiles').upsert({'id': userId}, ignoreDuplicates: true);

  Future<T> _call<T>(
    Future<T> Function() request, {
    Duration limit = _limit,
  }) async {
    try {
      return await _renewing(request).timeout(limit);
    } on Exception catch (e) {
      throw toBackendException(e);
    }
  }

  /// The library decides by this device's clock whether a token is still good.
  /// When that clock is behind, only the server notices.
  Future<T> _renewing<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on Exception catch (e) {
      final expired = switch (e) {
        PostgrestException(:final code) => code == 'PGRST303',
        AuthException(:final code) => code == 'bad_jwt',
        _ => false,
      };
      if (!expired) rethrow;
      await _client.auth.refreshSession();
      return request();
    }
  }
}

@visibleForTesting
LessonRecord parseProgressRow(Map<String, Object?> row) => switch (row) {
  {'lesson_id': final String id, 'completed_at': final String at} => (
    lessonId: id,
    completedAt: DateTime.parse(at).toUtc(),
  ),
  _ => throw const FormatException('bad lesson_progress row'),
};

@visibleForTesting
Activity parseActivityRow(Map<String, Object?> row) => switch (row) {
  {
    'day': final String day,
    'lesson_id': final String id,
    'goal': final int goal,
  }
      when isGoal(goal) =>
    (day: parseDay(day), lessonId: id, goal: goal),
  _ => throw const FormatException('bad lesson_activity row'),
};

@visibleForTesting
Profile parseProfileRow(Map<String, Object?> row) => switch (row) {
  {
    'daily_goal_lessons': final int goal,
    'display_name': final String? name,
    'photo': final String? photo,
    'frame': final String? frame,
    'role': final String? role,
    'bio': final String bio,
    'stickers': final String stickers,
  }
      when isGoal(goal) =>
    (
      goal: goal,
      name: name ?? '',
      photo: photo,
      frame: frame,
      about: (role: role, bio: bio, stickers: stickers),
    ),
  _ => throw const FormatException('bad profiles row'),
};

@visibleForTesting
EarnedReward parseRewardRow(Map<String, Object?> row) => switch (row) {
  {'reward_id': final String id, 'earned_at': final String at} => (
    id: id,
    at: DateTime.parse(at).toUtc(),
  ),
  _ => throw const FormatException('bad rewards row'),
};

@visibleForTesting
ClassSkip parseSkipRow(Map<String, Object?> row) => switch (row) {
  {'class_id': final String id, 'passed_at': final String at} => (
    classId: id,
    at: DateTime.parse(at).toUtc(),
  ),
  _ => throw const FormatException('bad class_skips row'),
};

@visibleForTesting
CoinEntry parseCoinRow(Map<String, Object?> row) => switch (row) {
  {
    'kind': final String kind,
    'ref': final String ref,
    'amount': final int amount,
  } =>
    (kind: kind, ref: ref, amount: amount),
  _ => throw const FormatException('bad coin_entries row'),
};

@visibleForTesting
BackendException toBackendException(Object cause) =>
    BackendException(switch (cause) {
      AuthException(code: 'otp_expired') => BackendError.wrongCode,
      AuthException(code: 'invalid_credentials') => BackendError.wrongPassword,
      AuthException(code: 'weak_password') => BackendError.weakPassword,
      AuthException(code: 'reauthentication_needed') => BackendError.oldSession,
      AuthException(code: 'email_address_invalid') => BackendError.badEmail,
      AuthException(code: 'email_exists') => BackendError.emailTaken,
      AuthException(statusCode: '429') ||
      PostgrestException(code: 'PT429') => BackendError.tooMany,
      PostgrestException(code: 'PT402') => BackendError.tooFewCoins,
      PostgrestException(code: 'PT403') => BackendError.notAllowed,
      PostgrestException(code: 'PT404') => BackendError.gone,
      PostgrestException(code: 'PT409', message: 'name taken') =>
        BackendError.nameTaken,
      PostgrestException(code: 'PT409') => BackendError.otherPrice,
      StorageException(statusCode: '403') => BackendError.notAllowed,
      StorageException(statusCode: '400' || '404') => BackendError.gone,
      AuthRetryableFetchException(statusCode: null) => BackendError.offline,
      AuthException() ||
      PostgrestException() ||
      StorageException() ||
      FormatException() => BackendError.other,
      TimeoutException() => BackendError.slow,
      // Whatever the http layer throws when it cannot reach the server.
      _ => BackendError.offline,
    }, cause);
