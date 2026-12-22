import 'package:shared_preferences/shared_preferences.dart';

const _emailKey = 'sign_in_email';
const _sentAtKey = 'sign_in_sent_at';

/// Remembers which address is waiting for a code. Android may close the app
/// while the learner reads the email. A code lives for an hour.
Future<({String email, Duration age})?> loadPendingSignIn() async {
  final prefs = await SharedPreferences.getInstance();
  final email = prefs.getString(_emailKey);
  final sentAt = prefs.getInt(_sentAtKey);
  if (email == null || sentAt == null) return null;
  final age = DateTime.now().difference(
    DateTime.fromMillisecondsSinceEpoch(sentAt),
  );
  return age.isNegative || age > const Duration(hours: 1)
      ? null
      : (email: email, age: age);
}

Future<void> savePendingSignIn(String email) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_emailKey, email);
  await prefs.setInt(_sentAtKey, DateTime.now().millisecondsSinceEpoch);
}

Future<void> clearPendingSignIn() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_emailKey);
  await prefs.remove(_sentAtKey);
}
