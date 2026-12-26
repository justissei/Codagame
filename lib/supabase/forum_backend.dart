import 'dart:typed_data';

import '../logic/content.dart';
import '../logic/learner.dart';
import '../store/progress_store.dart' show About, noAbout;

enum PostKind { chat, question, project }

/// Why someone reports a text or a person.
enum ForumReason { rude, unsafe, spam, private, other }

/// Something written in the forum. A reply is a post of its own kind, without
/// a class or code.
class ForumPost {
  const ForumPost({
    required this.id,
    required this.kind,
    required this.author,
    this.photo,
    this.frame,
    this.mine = false,
    required this.at,
    required this.body,
    this.classId,
    this.lessonId,
    this.step,
    this.code,
    this.picture,
    this.replies = 0,
    this.helpful,
  });

  final int id;

  /// Null for a reply, whose id counts apart from those of posts.
  final PostKind? kind;
  final String author;

  /// The names of a sticker and of a frame.
  final String? photo;
  final String? frame;
  final bool mine;
  final DateTime at;
  final String body;

  /// What a question is about, with the step of the lesson from 1. A project
  /// has a class only.
  final String? classId;
  final String? lessonId;
  final int? step;

  /// Only filled when the post was asked for by itself.
  final String? code;

  /// The name of a question's photo.
  final String? picture;
  final int replies;

  /// The id of the reply that the asker marked as helpful.
  final int? helpful;
}

/// The reader's own place in the forum. [news] when someone replied to them
/// since they last looked. [isPrivate] when others see only name and photo.
typedef ForumMe = ({String name, bool canWrite, bool news, bool isPrivate});

/// Someone in the forum as the others see them. The server leaves out what they
/// did not buy, their email, and the days they studied.
class ForumMember implements Learner {
  const ForumMember({
    required this.name,
    this.mine = false,
    this.photo,
    this.frame,
    this.about = noAbout,
    this.bestStreak = 0,
    this.xp = 0,
    this.done = const {},
    this.openedBoxes = const {},
    this.isPrivate = false,
  });

  @override
  final String name;
  final bool mine;
  @override
  final String? photo;
  @override
  final String? frame;
  @override
  final About about;
  @override
  final int bestStreak;
  final int xp;
  @override
  final Set<String> done;
  @override
  final Set<String> openedBoxes;

  /// Then the server leaves out all but the name and photo.
  final bool isPrivate;

  @override
  bool isDone(String lessonId) => done.contains(lessonId);

  /// The server checked it already.
  @override
  bool owns(String itemId) => true;

  @override
  int xpIn(Course course) => xp;
}

/// The forum on the server, for whoever is signed in. Every method may throw a
/// `BackendException`.
abstract interface class ForumBackend {
  /// Null until the learner has joined.
  Future<ForumMe?> me();

  /// Says yes to the rules, under a name nobody else has.
  Future<void> join(String name);

  /// Notes that the learner has looked at the forum.
  Future<void> seen();

  /// At most [forumPage] posts, newest first, older than [before] when given.
  Future<List<ForumPost>> list(
    Set<PostKind> kinds, {
    String? classId,
    int? before,
  });

  /// Null when it is gone, hidden, or by someone the learner blocked.
  Future<ForumPost?> post(int id);

  /// Oldest first.
  Future<List<ForumPost>> replies(int post);

  /// Null when nobody has this name, or the learner blocked them.
  Future<ForumMember?> person(String name);

  Future<void> write(
    PostKind kind,
    String body, {
    String? classId,
    String? lessonId,
    int? step,
    String? code,
    Uint8List? photo,
  });

  /// The photo of a question, by its name.
  Future<Uint8List> picture(String name);
  Future<void> reply(int post, String body);

  /// Marks the reply that helped; null takes the mark away.
  Future<void> mark(int post, int? reply);

  /// With its photo.
  Future<void> delete(ForumPost post);
  Future<void> report(ForumReason reason, ForumPost post);
  Future<void> reportMember(ForumReason reason, String name);
  Future<void> block(String name, {required bool blocked});
  Future<void> setPrivate({required bool on});

  /// The names of the people the learner blocked.
  Future<List<String>> blocked();

  /// Fires when anything changed, never what. Connected while it is heard.
  Stream<void> get changes;
}

/// How many posts the server gives at a time.
const forumPage = 30;
