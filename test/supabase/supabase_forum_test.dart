import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/supabase/forum_backend.dart';
import 'package:kodelima/supabase/supabase_forum.dart';

void main() {
  const me = {'name': 'Rani', 'can_write': true, 'news': false};
  const reply = {
    'id': 7,
    'author': 'Rani',
    'photo': null,
    'frame': null,
    'mine': false,
    'created_at': '2026-12-26T10:00:00+07:00',
    'body': 'Halo',
  };
  const post = {
    ...reply,
    'kind': 'question',
    'class_id': 'html-basics',
    'lesson_id': null,
    'step': null,
    'code': '<h1>',
    'helpful': 9,
    'replies': 2,
  };

  test('good rows are read, times in UTC', () {
    expect(parseForumMe(me).name, 'Rani');
    final answer = parseForumReply(reply);
    expect(answer.kind, isNull);
    expect(answer.at, DateTime.utc(2026, 12, 26, 3));
    final question = parseForumPost(post);
    expect(question.kind, PostKind.question);
    expect(question.code, '<h1>');
    expect((question.helpful, question.replies), (9, 2));
  });

  test('a missing field, a wrong type and an unknown kind are refused', () {
    void refused(
      Object? Function(Map<String, Object?>) parse,
      Map<String, Object?> row,
    ) => expect(() => parse(row), throwsFormatException);

    for (final (parse, row) in [
      (parseForumMe, me),
      (parseForumReply, reply),
      (parseForumPost, post),
    ]) {
      for (final key in row.keys) {
        refused(parse, {...row}..remove(key));
        refused(parse, {...row, key: const <int>[]});
      }
    }
    refused(parseForumPost, {...post, 'kind': 'iklan'});
    refused(parseForumReply, {...reply, 'created_at': 'kemarin'});
  });
}
