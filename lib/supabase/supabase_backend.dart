import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../store/progress_store.dart';
import 'backend.dart';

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
    await _client.from('profiles').upsert({
      'id': userId,
    }, ignoreDuplicates: true);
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
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST303') rethrow;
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
BackendException toBackendException(Object cause) =>
    BackendException(switch (cause) {
      AuthException(code: 'otp_expired') => BackendError.wrongCode,
      AuthException(code: 'email_address_invalid') => BackendError.badEmail,
      AuthException(statusCode: '429') => BackendError.tooMany,
      AuthRetryableFetchException(statusCode: null) => BackendError.offline,
      AuthException() ||
      PostgrestException() ||
      FormatException() => BackendError.other,
      TimeoutException() => BackendError.slow,
      // Whatever the http layer throws when it cannot reach the server.
      _ => BackendError.offline,
    }, cause);
