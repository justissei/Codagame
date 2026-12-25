import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/streak.dart';

DateTime d(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

/// One lesson on each of [count] days from [from].
List<Activity> run(DateTime from, int count) => [
  for (var i = 0; i < count; i++)
    (day: from.add(Duration(days: i)), lessonId: 'a/01', goal: 1),
];

void main() {
  test('nothing done is no streak', () {
    expect(streakOf([], d(1, 1)), (days: 0, freezes: 0));
  });

  test('counts up to today, or to yesterday while today is open', () {
    expect(streakOf(run(d(1, 1), 3), d(1, 3)).days, 3);
    expect(streakOf(run(d(1, 1), 3), d(1, 4)).days, 3);
    expect(streakOf(run(d(1, 1), 3), d(1, 5)).days, 0);
  });

  test('starts again after a gap', () {
    expect(streakOf([...run(d(1, 1), 3), ...run(d(1, 6), 2)], d(1, 7)).days, 2);
  });

  test('runs over the end of a month, a leap day and a year', () {
    expect(streakOf(run(d(1, 30), 4), d(2, 2)).days, 4);
    expect(streakOf(run(d(2, 27, 2028), 4), d(3, 1, 2028)).days, 4);
    expect(streakOf(run(d(12, 30), 4), d(1, 2, 2027)).days, 4);
  });

  test('a day counts only when its own goal was reached', () {
    Activity a(int day, String id, int goal) =>
        (day: d(1, day), lessonId: id, goal: goal);
    expect(streakOf([a(1, 'a/01', 2)], d(1, 1)).days, 0);
    expect(streakOf([a(1, 'a/01', 2), a(1, 'a/02', 2)], d(1, 1)).days, 1);
    // The goal went up during the day: the day stays reached.
    expect(streakOf([a(1, 'a/01', 1), a(1, 'a/02', 5)], d(1, 1)).days, 1);
  });

  group('weekOf', () {
    const r = DayMark.reached, s = DayMark.saved;

    test('runs from Monday to Sunday, with reached days marked', () {
      // 1 January 2026 is a Thursday.
      expect(weekOf(run(d(1, 1), 2), d(1, 2)), [
        null,
        null,
        null,
        r,
        r,
        null,
        null,
      ]);
      expect(weekOf(run(d(1, 1), 4), d(1, 5)), List.filled(7, null));
      expect(weekOf(run(d(1, 1), 4), d(1, 4)), [null, null, null, r, r, r, r]);
    });

    test('marks a day a freeze covered, not one that was just missed', () {
      // The 7th active day, Wednesday the 7th, brings the freeze.
      expect(weekOf(run(d(1, 1), 7), d(1, 11)), [r, r, r, s, null, null, null]);
    });

    test('a day below its goal and a future day stay unmarked', () {
      final days = <Activity>[
        (day: d(1, 5), lessonId: 'a/01', goal: 2),
        (day: d(1, 9), lessonId: 'a/01', goal: 1),
      ];
      expect(weekOf(days, d(1, 6)), List.filled(7, null));
    });
  });

  test('streakMarkOf tells learning from a freeze', () {
    expect(streakMarkOf([], d(1, 1)), isNull);
    expect(streakMarkOf(run(d(1, 1), 7), d(1, 7)), DayMark.reached);
    // Today is still open, so yesterday counts.
    expect(streakMarkOf(run(d(1, 1), 7), d(1, 8)), DayMark.reached);
    expect(streakMarkOf(run(d(1, 1), 7), d(1, 9)), DayMark.saved);
    expect(
      streakMarkOf([...run(d(1, 1), 7), ...run(d(1, 9), 1)], d(1, 9)),
      DayMark.reached,
    );
    expect(streakMarkOf(run(d(1, 1), 7), d(1, 10)), isNull, reason: 'broken');
  });

  group('freezes', () {
    test('one per 7 active days, two at most', () {
      expect(streakOf(run(d(1, 1), 6), d(1, 6)).freezes, 0);
      expect(streakOf(run(d(1, 1), 7), d(1, 7)).freezes, 1);
      expect(streakOf(run(d(1, 1), 30), d(1, 30)).freezes, 2);
    });

    test('the 7 days need not be in a row', () {
      final days = [...run(d(1, 1), 4), ...run(d(1, 10), 3)];
      expect(streakOf(days, d(1, 12)), (days: 3, freezes: 1));
    });

    test('covers one missed day without adding to the streak', () {
      final days = [...run(d(1, 1), 7), ...run(d(1, 9), 1)];
      expect(streakOf(days, d(1, 9)), (days: 8, freezes: 0));
      expect(streakOf(run(d(1, 1), 7), d(1, 9)), (days: 7, freezes: 0));
    });

    test('two freezes cover two days, the third breaks it', () {
      expect(streakOf(run(d(1, 1), 14), d(1, 17)), (days: 14, freezes: 0));
      expect(streakOf(run(d(1, 1), 14), d(1, 18)).days, 0);
    });

    test('is not spent on an open today or without a streak', () {
      expect(streakOf(run(d(1, 1), 7), d(1, 8)).freezes, 1);
      final late = [...run(d(1, 1), 6), ...run(d(1, 10), 1)];
      // The 7th active day is the 10th; the 11th, once missed, uses the freeze.
      expect(streakOf(late, d(1, 11)), (days: 1, freezes: 1));
      expect(streakOf(late, d(1, 12)), (days: 1, freezes: 0));
      expect(streakOf(late, d(1, 20)), (days: 0, freezes: 0));
    });
  });

  group('freezes from boxes', () {
    test('come on the day the box is opened, two at most', () {
      final days = run(d(1, 1), 3);
      expect(streakOf(days, d(1, 2), [d(1, 3)]).freezes, 0);
      expect(streakOf(days, d(1, 3), [d(1, 3)]).freezes, 1);
      expect(streakOf(days, d(1, 3), List.filled(3, d(1, 2))).freezes, 2);
      expect(streakOf([], d(1, 3), [d(1, 3)]), (days: 0, freezes: 1));
    });

    test('one that does not fit waits until there is room', () {
      final days = run(d(1, 1), 3);
      final boxes = List.filled(3, d(1, 3));
      // The 4th, 5th and 6th are covered, the 7th breaks the streak.
      expect(streakOf(days, d(1, 5), boxes), (days: 3, freezes: 2));
      expect(streakOf(days, d(1, 7), boxes), (days: 3, freezes: 0));
      expect(streakOf(days, d(1, 8), boxes), (days: 0, freezes: 0));
    });

    test('the weekly freeze goes first when there is room for one', () {
      final boxes = List.filled(2, d(1, 1));
      expect(streakOf(run(d(1, 1), 7), d(1, 7), boxes).freezes, 2);
      // One box, the weekly one: both kept. A later box still waits.
      final later = [d(1, 1), d(1, 7)];
      expect(streakOf(run(d(1, 1), 7), d(1, 9), later).days, 7);
      expect(streakOf(run(d(1, 1), 7), d(1, 10), later).days, 7);
      expect(streakOf(run(d(1, 1), 7), d(1, 11), later).days, 7);
      expect(streakOf(run(d(1, 1), 7), d(1, 12), later).days, 0);
    });

    test('cover the opening day, not a day missed before', () {
      final days = [...run(d(1, 1), 3), ...run(d(1, 5), 1)];
      expect(streakOf(days, d(1, 5), [d(1, 4)]), (days: 4, freezes: 0));
      expect(streakOf(days, d(1, 5), [d(1, 5)]), (days: 1, freezes: 1));
    });
  });

  test('every new record keeps the day it was reached', () {
    final broken = [...run(d(1, 30), 2), ...run(d(2, 10), 3)];
    expect(streakRecordDays(broken, d(3, 1)), [d(1, 30), d(1, 31), d(2, 12)]);
  });

  test('the longest streak outlives the current one', () {
    int bestStreakOf(List<Activity> activity, DateTime today) =>
        streakRecordDays(activity, today).length;
    expect(bestStreakOf([], d(1, 1)), 0);
    expect(bestStreakOf(run(d(1, 1), 3), d(1, 3)), 3);
    final broken = [...run(d(1, 1), 5), ...run(d(1, 10), 2)];
    expect(bestStreakOf(broken, d(1, 11)), 5);
    expect(bestStreakOf(broken, d(2, 20)), 5);
    // A freeze keeps it going but adds no day.
    final bridged = [...run(d(1, 1), 7), ...run(d(1, 9), 2)];
    expect(bestStreakOf(bridged, d(1, 10)), 9);
    expect(bestStreakOf(run(d(1, 1), 7), d(1, 4)), 4);
  });

  group('dates', () {
    test('a day is the date on this device, also late at night', () {
      expect(dayOf(DateTime(2026, 1, 31, 23, 59)), d(1, 31));
      expect(dayOf(DateTime(2026, 1, 31, 23, 59).toUtc()), d(1, 31));
      expect(dayOf(DateTime(2026, 2, 1, 0, 1).toUtc()), d(2, 1));
    });

    test('flying west: a day that has not come here yet waits', () {
      final days = run(d(1, 1), 3);
      expect(streakOf(days, d(1, 2)).days, 2);
      expect(streakOf(days, d(1, 3)).days, 3);
    });

    test('flying east over a date is a missed day like any other', () {
      final days = [...run(d(1, 1), 7), ...run(d(1, 9), 1)];
      expect(streakOf(days, d(1, 9)).days, 8);
    });
  });
}
