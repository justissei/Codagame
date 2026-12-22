import 'content.dart';
import 'sync.dart';

/// Guests may finish the first chapter; later chapters need an account, so
/// the progress is safe. Never locks when this build has no accounts.
bool needsLogin(Course course, String lessonId, AccountSync account) =>
    account.available &&
    !account.signedIn &&
    !course.chapters.first.lessons.any((l) => l.id == lessonId);
