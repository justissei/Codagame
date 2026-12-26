import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/supabase/forum_backend.dart';
import 'package:kodelima/supabase/supabase_backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What the app asks of the server for a photo, against a small server here.
void main() {
  late HttpServer server;
  late SupabaseClient client;
  late ForumBackend forum;
  late List<String> asked;
  late String body;
  late int postStatus;
  final overrides = HttpOverrides.current;

  setUp(() async {
    // Widget tests in the same run answer every request with 400.
    HttpOverrides.global = null;
    asked = [];
    postStatus = 200;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final sent = await request.fold(
        <int>[],
        (all, part) => all..addAll(part),
      );
      final path = request.uri.path;
      asked.add(
        '${request.method} ${path.replaceAll(RegExp('[0-9a-f-]{36}'), '*')}',
      );
      final posting = path.endsWith('/forum_post');
      if (posting || request.method == 'DELETE') body = utf8.decode(sent);
      final refused = posting && postStatus != 200;
      request.response
        ..statusCode = refused ? postStatus : 200
        ..headers.contentType = ContentType.json
        ..write(
          refused
              ? '{"code": "PT$postStatus", "message": "no"}'
              : request.method == 'DELETE'
              ? '[]'
              : '{"Key": "x", "Id": "x"}',
        );
      await request.response.close();
    });
    client = SupabaseClient('http://localhost:${server.port}', 'key');
    forum = SupabaseBackend(client).forum;
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
    HttpOverrides.global = overrides;
  });

  const upload = 'POST /storage/v1/object/forum-photos/*.jpg';
  const post = 'POST /rest/v1/rpc/forum_post';
  const remove = 'DELETE /storage/v1/object/forum-photos';

  Future<void> ask() => forum.write(
    PostKind.question,
    'Kenapa begini?',
    classId: 'html-basics',
    photo: Uint8List(8),
  );

  test('the photo goes first, and the question names it', () async {
    await ask();
    expect(asked, [upload, post]);
    final picture = (jsonDecode(body) as Map)['picture'] as String;
    expect(picture, matches(r'^[0-9a-f-]{36}\.jpg$'));
  });

  test('a refused question takes its photo back', () async {
    postStatus = 429;
    await expectLater(
      ask(),
      throwsA(
        isA<BackendException>().having(
          (e) => e.error,
          'error',
          BackendError.tooMany,
        ),
      ),
    );
    while (asked.length < 3) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(asked, [upload, post, remove]);
  });

  test('deleting a question deletes its photo first', () async {
    await forum.delete(
      ForumPost(
        id: 1,
        author: 'kamu',
        mine: true,
        at: DateTime.utc(2026),
        body: 'Kenapa begini?',
        kind: PostKind.question,
        picture: 'a.jpg',
      ),
    );
    expect(asked, [remove, 'POST /rest/v1/rpc/forum_delete']);
    expect(body, contains('a.jpg'));
  });
}
