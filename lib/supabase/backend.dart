import '../logic/streak.dart';
import '../store/progress_store.dart';
import 'forum_backend.dart';

enum BackendError {
  offline,
  slow,
  wrongCode,
  wrongPassword,
  weakPassword,
  oldSession,
  badEmail,
  emailTaken,
  tooMany,
  tooFewCoins,
  otherPrice,
  nameTaken,
  notAllowed,
  gone,
  other,
}

class BackendException implements Exception {
  const BackendException(this.error, [this.cause]);

  final BackendError error;
  final Object? cause;

  @override
  String toString() => 'BackendException(${error.name}): $cause';
}

typedef Profile = ({
  int goal,
  String name,
  String? photo,
  String? frame,
  About about,
});

enum ReportReason { answer, unclear, typo, other }

/// What a learner says is wrong with an exercise. [message] may be empty, and
/// [answer] is null when they had not answered.
typedef Report = ({
  String lessonId,
  String exerciseId,
  ReportReason reason,
  String message,
  String? answer,
});

/// The account server. Every method may throw a [BackendException].
abstract interface class Backend {
  /// The account with a session on this device; null when there is none.
  String? get userId;
  String? get email;

  /// Fires when a session starts or ends.
  Stream<void> get authChanges;

  Future<void> sendCode(String email);
  Future<void> verifyCode(String email, String code);

  Future<void> signInWithPassword(String email, String password);

  /// Whether the account has a password, as far as this session knows.
  bool get hasPassword;

  /// Checks a code from [sendCode] for the account that is signed in already.
  Future<void> confirmCode(String code);

  /// Gives the signed-in account a password, or another one.
  Future<void> setPassword(String password);

  /// Sends one code to the account's address and another to [newEmail]. Both
  /// must be confirmed before the address changes, the old one first.
  Future<void> changeEmail(String newEmail);
  Future<void> confirmEmailChange(String address, String code);

  /// Ends the session on this device only. Works offline.
  Future<void> signOut();

  Future<void> saveProgress(
    String userId,
    List<LessonRecord> rows,
    int Function(String lessonId) xpOf,
  );
  Future<List<LessonRecord>> fetchProgress(String userId);

  /// Replaces the goal of rows the account already has.
  Future<void> saveActivity(String userId, List<Activity> rows);
  Future<List<Activity>> fetchActivity(String userId);

  Future<void> saveGoal(String userId, int goal);

  /// Empty for no name.
  Future<void> saveName(String userId, String name);

  /// The name of a sticker; null for no photo.
  Future<void> savePhoto(String userId, String? photo);

  /// The name of a frame; null for none.
  Future<void> saveFrame(String userId, String? frame);

  Future<void> saveAbout(String userId, About about);

  /// Null when nothing was saved for this account yet.
  Future<Profile?> fetchProfile(String userId);

  /// Keeps the time of a reward the account already has.
  Future<void> saveRewards(String userId, List<EarnedReward> rows);
  Future<List<EarnedReward>> fetchRewards(String userId);

  /// Keeps the time of an exam the account already passed.
  Future<void> saveSkips(String userId, List<ClassSkip> rows);
  Future<List<ClassSkip>> fetchSkips(String userId);

  Future<List<CoinEntry>> fetchCoins(String userId);

  /// Buys something for the signed-in account at the [price] it was shown.
  /// Buying it again changes nothing.
  Future<void> buy(String itemId, int price);

  /// Works without a session too; the report then carries no account.
  Future<void> sendReport(Report report);

  ForumBackend get forum;
}
