import 'dart:async';
import 'dart:convert';

import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/supabase/supabase_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
    TimeoutException('x'): BackendError.slow,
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

  group('over a fake connection', () {
    late List<http.Request> requests;
    late Future<http.Response> Function(http.Request) answer;
    late SupabaseBackend backend;

    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

    http.Response session() {
      String part(Object value) =>
          base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
      final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
      return json({
        'access_token':
            '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'exp': exp, 'sub': 'A'})}.${part('x')}',
        'token_type': 'bearer',
        'expires_in': 3600,
        'refresh_token': 'r',
        'user': {
          'id': 'A',
          'aud': 'authenticated',
          'email': 'a@email.com',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      });
    }

    setUp(() {
      requests = [];
      answer = (_) async => session();
      final client = SupabaseClient(
        'https://x.supabase.co',
        'k',
        authOptions: const AuthClientOptions(
          autoRefreshToken: false,
          authFlowType: AuthFlowType.implicit,
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          final response = await answer(request);
          return http.Response(
            response.body,
            response.statusCode,
            headers: response.headers,
            request: request,
          );
        }),
      );
      backend = SupabaseBackend(client);
    });

    testWidgets('a code that takes 40 seconds still signs in', (tester) async {
      answer = (_) =>
          Future.delayed(const Duration(seconds: 40), () => session());
      Object? error;
      var done = false;
      unawaited(
        backend
            .verifyCode('a@email.com', '123456')
            .then((_) => done = true, onError: (Object e) => error = e),
      );
      await tester.pump(const Duration(seconds: 41));
      await tester.pump();
      expect(error, isNull);
      expect(done, isTrue);
      expect(backend.userId, 'A');
    });

    test('a used code is fine when it already signed this email in', () async {
      await backend.verifyCode('a@email.com', '123456');
      answer = (_) async =>
          json({'error_code': 'otp_expired', 'msg': 'expired'}, 403);
      await backend.verifyCode('a@email.com', '123456');
      await expectLater(
        backend.verifyCode('b@email.com', '123456'),
        throwsA(
          isA<BackendException>().having(
            (e) => e.error,
            'error',
            BackendError.wrongCode,
          ),
        ),
      );
    });

    test('a token the server calls expired is renewed once', () async {
      await backend.verifyCode('a@email.com', '123456');
      var refused = false;
      answer = (request) async {
        if (request.url.path.contains('/auth/')) return session();
        if (refused) return json(<Object>[]);
        refused = true;
        return json({'code': 'PGRST303', 'message': 'JWT expired'}, 401);
      };
      expect(await backend.fetchProgress('A'), isEmpty);

      requests.clear();
      answer = (request) async => request.url.path.contains('/auth/')
          ? session()
          : json({'code': 'PGRST303', 'message': 'JWT expired'}, 401);
      await expectLater(
        backend.fetchProgress('A'),
        throwsA(isA<BackendException>()),
      );
      expect(requests, hasLength(3));
    });

    test('progress is sent as rows that never replace older ones', () async {
      answer = (_) async => http.Response('', 201);
      await backend.saveProgress('A', [
        (lessonId: 'a/01', completedAt: DateTime.utc(2026)),
      ], (_) => 10);
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/profiles',
        '/rest/v1/lesson_progress',
      ]);
      for (final request in requests) {
        expect(
          request.headers['Prefer'],
          contains('resolution=ignore-duplicates'),
        );
      }
      expect(jsonDecode(requests.last.body), [
        {
          'user_id': 'A',
          'lesson_id': 'a/01',
          'completed_at': '2026-01-01T00:00:00.000Z',
          'xp': 10,
        },
      ]);
    });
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
