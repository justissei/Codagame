import 'dart:async';
import 'dart:convert';

import 'package:kodelima/store/progress_store.dart';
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
    const AuthApiException('x', statusCode: '400', code: 'invalid_credentials'):
        BackendError.wrongPassword,
    AuthWeakPasswordException(message: 'x', statusCode: '422', reasons: []):
        BackendError.weakPassword,
    const AuthApiException(
      'x',
      statusCode: '400',
      code: 'reauthentication_needed',
    ): BackendError.oldSession,
    const AuthApiException('x', statusCode: '429'): BackendError.tooMany,
    const AuthApiException('x', statusCode: '422', code: 'email_exists'):
        BackendError.emailTaken,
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
    const PostgrestException(message: 'x', code: 'PT429'): BackendError.tooMany,
    const PostgrestException(message: 'x', code: 'PT402'):
        BackendError.tooFewCoins,
    const PostgrestException(message: 'x', code: 'PT409'):
        BackendError.otherPrice,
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

    http.Response session([String email = 'a@email.com']) {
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
          'email': email,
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

    test(
      'a password signs in, and setting the same one again is fine',
      () async {
        await backend.signInWithPassword('a@email.com', 'rahasia 12');
        expect(backend.userId, 'A');
        expect(requests.single.url.queryParameters['grant_type'], 'password');
        answer = (_) async =>
            json({'error_code': 'same_password', 'msg': 'same'}, 422);
        await backend.setPassword('rahasia 12');
        final sent = requests.map((r) => r.body).where((b) => b.isNotEmpty);
        expect(
          sent.map(jsonDecode),
          contains(
            equals({
              'password': 'rahasia 12',
              'data': {'has_password': true},
            }),
          ),
        );
      },
    );

    test(
      'a wrong code never confirms, though the email is signed in',
      () async {
        await backend.verifyCode('a@email.com', '123456');
        answer = (_) async =>
            json({'error_code': 'otp_expired', 'msg': 'expired'}, 403);
        await expectLater(
          backend.confirmCode('654321'),
          throwsA(isA<BackendException>()),
        );
      },
    );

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

    test('an email change takes a code from each address', () async {
      await backend.verifyCode('a@email.com', '123456');
      requests.clear();
      answer = (_) async => json({
        'id': 'A',
        'aud': 'authenticated',
        'email': 'a@email.com',
        'new_email': 'b@email.com',
        'app_metadata': <String, Object>{},
        'user_metadata': <String, Object>{},
        'created_at': '2026-01-01T00:00:00Z',
      });
      await backend.changeEmail('b@email.com');
      expect(requests.single.method, 'PUT');
      expect(requests.single.url.path, '/auth/v1/user');
      expect(
        jsonDecode(requests.single.body),
        containsPair('email', 'b@email.com'),
      );

      // The server answers the first code without a session.
      answer = (_) async =>
          json({'msg': 'proceed to the other', 'code': '200'});
      await backend.confirmEmailChange('a@email.com', '111111');
      expect(backend.userId, 'A');
      expect(backend.email, 'a@email.com');
      expect(
        jsonDecode(requests.last.body),
        allOf(
          containsPair('email', 'a@email.com'),
          containsPair('token', '111111'),
          containsPair('type', 'email_change'),
        ),
      );

      answer = (_) async => session('b@email.com');
      await backend.confirmEmailChange('b@email.com', '222222');
      expect(backend.email, 'b@email.com');
    });

    test('a wrong code for the old address is never taken as right', () async {
      await backend.verifyCode('a@email.com', '123456');
      answer = (_) async =>
          json({'error_code': 'otp_expired', 'msg': 'expired'}, 403);
      for (final address in ['a@email.com', 'b@email.com']) {
        await expectLater(
          backend.confirmEmailChange(address, '123456'),
          throwsA(isA<BackendException>()),
        );
      }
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

    test('an email change renews an expired token once', () async {
      await backend.verifyCode('a@email.com', '123456');
      requests.clear();
      var refused = false;
      answer = (request) async {
        if (request.url.path.endsWith('/token')) return session();
        if (refused) {
          return json({
            'id': 'A',
            'aud': 'authenticated',
            'email': 'a@email.com',
            'app_metadata': <String, Object>{},
            'user_metadata': <String, Object>{},
            'created_at': '2026-01-01T00:00:00Z',
          });
        }
        refused = true;
        return json({'error_code': 'bad_jwt', 'msg': 'expired'}, 403);
      };
      await backend.changeEmail('b@email.com');
      expect(requests, hasLength(3));
    });

    const report = (
      lessonId: 'a/01',
      exerciseId: 'q1',
      reason: ReportReason.answer,
      message: '',
      answer: '<p>',
    );

    test('a guest sends a report without a name', () async {
      answer = (_) async => http.Response('', 201);
      await backend.sendReport(report);
      expect(requests.single.url.path, '/rest/v1/error_reports');
      // Asking for the row back would be refused: nobody may read them.
      expect(
        requests.single.headers['Prefer'] ?? '',
        isNot(contains('return=representation')),
      );
      expect(jsonDecode(requests.single.body), {
        'user_id': null,
        'lesson_id': 'a/01',
        'exercise_id': 'q1',
        'reason': 'answer',
        'message': null,
        'answer': '<p>',
      });
    });

    test('a signed-in report has a profile to point at, and fits', () async {
      await backend.verifyCode('a@email.com', '123456');
      requests.clear();
      answer = (_) async => http.Response('', 201);
      await backend.sendReport((
        lessonId: 'a/01',
        exerciseId: 'q1',
        reason: ReportReason.other,
        message: '\u0000${'x' * 1001}',
        answer: 'x' * 4001,
      ));
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/profiles',
        '/rest/v1/error_reports',
      ]);
      final row = jsonDecode(requests.last.body) as Map<String, Object?>;
      expect(row['user_id'], 'A');
      expect(row['message'], 'x' * 1000);
      expect(row['answer'], hasLength(4000));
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

    test('days are sent as rows that take over the new goal', () async {
      answer = (_) async => http.Response('', 201);
      await backend.saveActivity('A', [
        (day: DateTime.utc(2026, 1, 31), lessonId: 'a/01', goal: 2),
      ]);
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/profiles',
        '/rest/v1/lesson_activity',
      ]);
      expect(
        requests.last.headers['Prefer'],
        contains('resolution=merge-duplicates'),
      );
      expect(jsonDecode(requests.last.body), [
        {'user_id': 'A', 'day': '2026-01-31', 'lesson_id': 'a/01', 'goal': 2},
      ]);
    });

    test('days are read page by page', () async {
      answer = (request) async {
        final offset = int.parse(request.url.queryParameters['offset']!);
        return json([
          for (var i = offset; i < 1001 && i < offset + 1000; i++)
            {'day': '2026-01-01', 'lesson_id': 'a/$i', 'goal': 1},
        ]);
      };
      final all = await backend.fetchActivity('A');
      expect(all, hasLength(1001));
      expect(all.last.lessonId, 'a/1000');
      expect(requests, hasLength(2));
      expect(
        requests.first.url.queryParameters['order'],
        'day.asc.nullslast,lesson_id.asc.nullslast',
      );
    });

    test('the goal changes only that column of the own profile', () async {
      answer = (_) async => http.Response('', 204);
      await backend.saveGoal('A', 3);
      expect(requests.map((r) => r.method), ['POST', 'PATCH']);
      expect(requests.last.url.queryParameters['id'], 'eq.A');
      expect(jsonDecode(requests.last.body), {'daily_goal_lessons': 3});
    });

    test('the name changes only that column, and empty clears it', () async {
      answer = (_) async => http.Response('', 204);
      await backend.saveName('A', 'Rani');
      expect(requests.last.url.queryParameters['id'], 'eq.A');
      expect(jsonDecode(requests.last.body), {'display_name': 'Rani'});
      await backend.saveName('A', '');
      expect(jsonDecode(requests.last.body), {'display_name': null});
    });

    test('the photo changes only that column, and none clears it', () async {
      answer = (_) async => http.Response('', 204);
      await backend.savePhoto('A', 'html');
      expect(requests.last.url.queryParameters['id'], 'eq.A');
      expect(jsonDecode(requests.last.body), {'photo': 'html'});
      await backend.savePhoto('A', null);
      expect(jsonDecode(requests.last.body), {'photo': null});
    });

    test('the frame changes only that column', () async {
      answer = (_) async => http.Response('', 204);
      await backend.saveFrame('A', 'garis');
      expect(requests.last.url.queryParameters['id'], 'eq.A');
      expect(jsonDecode(requests.last.body), {'frame': 'garis'});
    });

    test('the profile changes only its own columns', () async {
      answer = (_) async => http.Response('', 204);
      await backend.saveAbout('A', (role: 'design', bio: 'Hai', stickers: ''));
      expect(requests.last.url.queryParameters['id'], 'eq.A');
      expect(jsonDecode(requests.last.body), {
        'role': 'design',
        'bio': 'Hai',
        'stickers': '',
      });
    });

    test('buying names the thing and the price that was shown', () async {
      answer = (_) async => http.Response('', 204);
      await backend.buy('sticker-riak', 50);
      expect(requests.last.url.path, '/rest/v1/rpc/buy_item');
      expect(jsonDecode(requests.last.body), {
        'item': 'sticker-riak',
        'expected': 50,
      });
      answer = (_) async => http.Response(
        jsonEncode({'code': 'PT402', 'message': 'not enough coins'}),
        402,
      );
      await expectLater(
        backend.buy('sticker-riak', 50),
        throwsA(
          isA<BackendException>().having(
            (e) => e.error,
            'error',
            BackendError.tooFewCoins,
          ),
        ),
      );
    });

    test('keping are read page by page', () async {
      answer = (request) async => json([
        if (request.url.queryParameters['offset'] == '0')
          for (var i = 0; i < 1000; i++)
            {'kind': 'goal', 'ref': '$i', 'amount': 5}
        else
          {'kind': 'purchase', 'ref': 'sticker-riak', 'amount': -50},
      ]);
      final coins = await backend.fetchCoins('A');
      expect(coins, hasLength(1001));
      expect(coins.last, (kind: 'purchase', ref: 'sticker-riak', amount: -50));
      expect(() => parseCoinRow({'kind': 'goal'}), throwsFormatException);
    });

    test('rewards are added without replacing older ones', () async {
      answer = (_) async => http.Response('', 201);
      await backend.saveRewards('A', [
        (id: 'html-basics', at: DateTime.utc(2026)),
      ]);
      expect(requests.map((r) => r.url.path), [
        '/rest/v1/profiles',
        '/rest/v1/rewards',
      ]);
      expect(
        requests.last.headers['Prefer'],
        contains('resolution=ignore-duplicates'),
      );
      expect(jsonDecode(requests.last.body), [
        {
          'user_id': 'A',
          'reward_id': 'html-basics',
          'earned_at': '2026-01-01T00:00:00.000Z',
        },
      ]);
    });

    test('rewards are read back, and bad rows refused', () async {
      answer = (_) async => json([
        {'reward_id': 'html-basics', 'earned_at': '2026-01-01T07:00:00+07:00'},
      ]);
      expect(await backend.fetchRewards('A'), [
        (id: 'html-basics', at: DateTime.utc(2026)),
      ]);
      expect(() => parseRewardRow({'reward_id': 'a'}), throwsFormatException);
    });

    test('passed exams are added, read back, and bad rows refused', () async {
      answer = (_) async => http.Response('', 201);
      await backend.saveSkips('A', [
        (classId: 'html-basics', at: DateTime.utc(2026)),
      ]);
      expect(requests.last.url.path, '/rest/v1/class_skips');
      expect(
        requests.last.headers['Prefer'],
        contains('resolution=ignore-duplicates'),
      );
      expect(jsonDecode(requests.last.body), [
        {
          'user_id': 'A',
          'class_id': 'html-basics',
          'passed_at': '2026-01-01T00:00:00.000Z',
        },
      ]);
      answer = (_) async => json([
        {'class_id': 'html-basics', 'passed_at': '2026-01-01T07:00:00+07:00'},
      ]);
      expect(await backend.fetchSkips('A'), [
        (classId: 'html-basics', at: DateTime.utc(2026)),
      ]);
      expect(() => parseSkipRow({'class_id': 'a'}), throwsFormatException);
    });

    test('a profile is read back, and may not exist yet', () async {
      answer = (_) async => json(<Object>[]);
      expect(await backend.fetchProfile('A'), isNull);
      answer = (_) async => json([
        {
          'daily_goal_lessons': 4,
          'display_name': null,
          'photo': null,
          'frame': null,
          'role': null,
          'bio': '',
          'stickers': '',
        },
      ]);
      expect(await backend.fetchProfile('A'), (
        goal: 4,
        name: '',
        photo: null,
        frame: null,
        about: noAbout,
      ));
      answer = (_) async => json([
        {
          'daily_goal_lessons': 1,
          'display_name': 'Rani',
          'photo': 'html',
          'frame': 'garis',
          'role': null,
          'bio': '',
          'stickers': '',
        },
      ]);
      expect(await backend.fetchProfile('A'), (
        goal: 1,
        name: 'Rani',
        photo: 'html',
        frame: 'garis',
        about: noAbout,
      ));
    });
  });

  test('bad day and goal rows are refused', () {
    const good = {'day': '2026-01-01', 'lesson_id': 'a/01', 'goal': 1};
    expect(parseActivityRow(good).day, DateTime.utc(2026));
    for (final bad in <Map<String, Object?>>[
      {...good, 'day': '2026-02-30'},
      {...good, 'day': '2026-01-01T00:00:00'},
      {...good, 'lesson_id': null},
      {...good, 'goal': 0},
      {...good, 'goal': '1'},
    ]) {
      expect(() => parseActivityRow(bad), throwsFormatException);
    }
    for (final bad in [null, 0, 21, '1']) {
      expect(
        () => parseProfileRow({
          'daily_goal_lessons': bad,
          'display_name': null,
          'photo': null,
          'frame': null,
          'role': null,
          'bio': '',
          'stickers': '',
        }),
        throwsFormatException,
      );
    }
    for (final bad in [
      {'daily_goal_lessons': 1},
      {
        'daily_goal_lessons': 1,
        'display_name': 7,
        'photo': null,
        'frame': null,
        'role': null,
        'bio': '',
        'stickers': '',
      },
      {'daily_goal_lessons': 1, 'display_name': null},
      {
        'daily_goal_lessons': 1,
        'display_name': null,
        'photo': 7,
        'frame': null,
        'role': null,
        'bio': '',
        'stickers': '',
      },
      {
        'daily_goal_lessons': 1,
        'display_name': null,
        'photo': null,
        'frame': 7,
        'role': null,
        'bio': '',
        'stickers': '',
      },
      {'daily_goal_lessons': 1, 'display_name': null, 'photo': null},
      {
        'daily_goal_lessons': 1,
        'display_name': null,
        'photo': null,
        'frame': null,
        'role': null,
        'bio': null,
        'stickers': '',
      },
    ]) {
      expect(() => parseProfileRow(bad), throwsFormatException);
    }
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
