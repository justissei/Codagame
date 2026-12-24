import 'package:kodelima/logic/reminder.dart';

/// A phone's notifications in memory.
class FakeReminders implements Reminders {
  bool allowed = true;
  bool broken = false;
  int asked = 0;
  int calls = 0;
  List<DateTime> planned = [];

  @override
  Future<bool> allow() async {
    asked++;
    return allowed;
  }

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<void> schedule(List<DateTime> times) async {
    calls++;
    if (broken) throw StateError('no alarms');
    planned = times;
  }
}
