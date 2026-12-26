import '../store/progress_store.dart' show About;
import 'content.dart';

/// What stickers, ranks and profiles are worked out from: the learner on this
/// phone, or someone from the forum.
abstract interface class Learner {
  String get name;

  /// The names of a sticker and of a frame; null for none.
  String? get photo;
  String? get frame;
  About get about;
  bool isDone(String lessonId);
  Set<String> get done;
  Set<String> get openedBoxes;
  int get bestStreak;
  bool owns(String itemId);
  int xpIn(Course course);
}
