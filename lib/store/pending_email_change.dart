import 'package:shared_preferences/shared_preferences.dart';

const _key = 'email_change';

/// An email change waiting for its codes: whether the old address is already
/// confirmed, and how long ago the codes were sent.
typedef PendingEmailChange = ({String to, bool oldConfirmed, Duration age});

/// Remembers the change [from] this address, like a pending sign-in: Android
/// may close the app while the learner reads the emails.
Future<PendingEmailChange?> loadPendingEmailChange(String from) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getStringList(_key)
      case [final savedFrom, final to, final sentAt, final step]
      when savedFrom == from) {
    final age = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(int.tryParse(sentAt) ?? 0),
    );
    if (age.isNegative || age > const Duration(hours: 1)) return null;
    return (to: to, oldConfirmed: step == 'new', age: age);
  }
  return null;
}

Future<void> savePendingEmailChange(String from, String to) async {
  final prefs = await SharedPreferences.getInstance();
  final now = DateTime.now().millisecondsSinceEpoch;
  await prefs.setStringList(_key, [from, to, '$now', 'old']);
}

Future<void> savePendingOldConfirmed() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getStringList(_key) case [final from, final to, final at, _]) {
    await prefs.setStringList(_key, [from, to, at, 'new']);
  }
}

Future<void> clearPendingEmailChange() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_key);
}
