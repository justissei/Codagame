import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/reminder.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_reminders.dart';

void main() {
  const evening = 19 * 60;

  test('one a day for two weeks, starting today', () {
    final times = reminderTimes(
      DateTime(2026, 1, 25, 8),
      evening,
      goalMet: false,
    );
    expect(times, hasLength(14));
    expect(times.first, DateTime(2026, 1, 25, 19));
    expect(times[7], DateTime(2026, 2, 1, 19), reason: 'next month');
    expect(times.last, DateTime(2026, 2, 7, 19));
  });

  test('not today when the time has passed or the goal is met', () {
    final tomorrow = DateTime(2027, 1, 1, 19);
    for (final (now, goalMet) in [
      (DateTime(2026, 12, 31, 19), false),
      (DateTime(2026, 12, 31, 22), false),
      (DateTime(2026, 12, 31, 8), true),
    ]) {
      final times = reminderTimes(now, evening, goalMet: goalMet);
      expect(times.first, tomorrow, reason: '$now $goalMet');
      expect(times, hasLength(13));
    }
  });

  test('clock text', () {
    expect(clock(0), '00.00');
    expect(clock(evening + 5), '19.05');
  });

  group('the phone follows the saved reminder', () {
    late ProgressStore progress;
    late FakeReminders phone;
    var now = DateTime(2026, 1, 1, 8);

    setUp(() async {
      now = DateTime(2026, 1, 1, 8);
      SharedPreferences.setMockInitialValues({});
      progress = await ProgressStore.load(now: () => now);
      phone = FakeReminders();
    });

    test('nothing is asked or planned while it is off', () async {
      keepReminders(progress, phone);
      await pumpEventQueue();
      expect(phone.asked, 0);
      expect(phone.planned, isEmpty);
    });

    test('plans, moves, skips a met day, and stops', () async {
      keepReminders(progress, phone);
      await progress.setReminder(evening);
      await pumpEventQueue();
      expect(phone.planned.first, DateTime(2026, 1, 1, 19));

      await progress.setReminder(20 * 60);
      await pumpEventQueue();
      expect(phone.planned.first, DateTime(2026, 1, 1, 20));

      await progress.markDone('a/01');
      await pumpEventQueue();
      expect(phone.planned.first, DateTime(2026, 1, 2, 20));

      await progress.setReminder(null);
      await pumpEventQueue();
      expect(phone.planned, isEmpty);
    });

    test('plans again on a new day, but not for every change', () async {
      await progress.setReminder(evening);
      keepReminders(progress, phone);
      await pumpEventQueue();
      final calls = phone.calls;
      await progress.setName('Rani');
      await pumpEventQueue();
      expect(phone.calls, calls);

      now = DateTime(2026, 1, 2, 8);
      progress.refreshDay();
      await pumpEventQueue();
      expect(phone.planned.last, DateTime(2026, 1, 15, 19));
    });

    test('a failure is tried again at the next change', () async {
      keepReminders(progress, phone);
      await pumpEventQueue();
      phone.broken = true;
      await progress.setReminder(evening);
      await pumpEventQueue();
      phone.broken = false;
      progress.refreshDay();
      await pumpEventQueue();
      expect(phone.planned, isNotEmpty);
    });
  });
}
