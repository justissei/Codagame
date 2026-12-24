import 'package:flutter/foundation.dart';

import '../store/progress_store.dart';

/// Reminders stop on their own when the app stays closed this many days.
const _days = 14;

/// When to remind, in local time. [minutes] counts from midnight. A day whose
/// goal is met needs no reminder.
List<DateTime> reminderTimes(
  DateTime now,
  int minutes, {
  required bool goalMet,
}) => [
  for (var i = goalMet ? 1 : 0; i < _days; i++)
    if (DateTime(now.year, now.month, now.day + i, 0, minutes) case final at
        when at.isAfter(now))
      at,
];

/// Minutes from midnight as shown to the learner, like "19.05".
String clock(int minutes) =>
    '${'${minutes ~/ 60}'.padLeft(2, '0')}.${'${minutes % 60}'.padLeft(2, '0')}';

/// The phone's notifications.
abstract interface class Reminders {
  /// Asks for permission when the phone wants that. False when refused.
  Future<bool> allow();

  /// Whether notifications get through now. Never asks.
  Future<bool> isAllowed();

  /// Replaces everything planned before, and clears a reminder on screen.
  Future<void> schedule(List<DateTime> times);
}

/// Keeps the phone's planned reminders equal to what [progress] asks for, for
/// as long as the app runs.
void keepReminders(ProgressStore progress, Reminders phone) {
  List<DateTime>? planned;
  var queue = Future<void>.value();
  void update() {
    final times = progress.reminderTimes;
    if (listEquals(times, planned)) return;
    planned = times;
    queue = queue.then((_) async {
      try {
        await phone.schedule(times);
      } catch (e) {
        debugPrint('Reminders could not be planned: $e');
        planned = null;
      }
    });
  }

  progress.addListener(update);
  update();
}
