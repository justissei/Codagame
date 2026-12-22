import 'dart:async';

import 'package:codagame/supabase/backend.dart';
import 'package:codagame/supabase/supabase_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final errors = <Object, BackendError>{
    const AuthApiException('x', statusCode: '403', code: 'otp_expired'):
        BackendError.wrongCode,
    const AuthApiException('x', statusCode: '429'): BackendError.tooMany,
    const AuthApiException(
      'x',
      statusCode: '400',
      code: 'email_address_invalid',
    ): BackendError.badEmail,
    AuthRetryableFetchException(): BackendError.offline,
    AuthRetryableFetchException(statusCode: '503'): BackendError.other,
    TimeoutException('x'): BackendError.offline,
    // What the http package throws without a connection, on every platform.
    Exception('ClientException: Failed host lookup'): BackendError.offline,
    const AuthApiException('x', statusCode: '500'): BackendError.other,
    const PostgrestException(message: 'x', code: '42501'): BackendError.other,
    const FormatException('x'): BackendError.other,
  };
  for (final MapEntry(key: cause, value: error) in errors.entries) {
    test('$cause becomes ${error.name}', () {
      final e = toBackendException(cause);
      expect(e.error, error);
      expect(e.cause, cause);
    });
  }

  test('a valid row is read, in UTC', () {
    expect(
      parseProgressRow({
        'lesson_id': 'a/01',
        'completed_at': '2026-01-01T08:00:00+07:00',
      }),
      (lessonId: 'a/01', completedAt: DateTime.utc(2026, 1, 1, 1)),
    );
  });

  final badRows = <String, Map<String, Object?>>{
    'missing id': {'completed_at': '2026-01-01T00:00:00Z'},
    'id of the wrong type': {
      'lesson_id': 1,
      'completed_at': '2026-01-01T00:00:00Z',
    },
    'missing date': {'lesson_id': 'a/01'},
    'bad date': {'lesson_id': 'a/01', 'completed_at': 'kemarin'},
  };
  for (final MapEntry(key: name, value: row) in badRows.entries) {
    test('$name is refused', () {
      expect(() => parseProgressRow(row), throwsFormatException);
    });
  }

  for (final (url, key) in [
    ('', ''),
    ('https://x.supabase.co', ''),
    ('', 'k'),
  ]) {
    test('no backend for url "$url" and key "$key"', () async {
      expect(await connectBackend(url: url, key: key), isNull);
    });
  }
}
