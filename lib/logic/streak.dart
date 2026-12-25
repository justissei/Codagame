/// One lesson finished on one day, repeats included. [day] is a [dayOf] value;
/// [goal] is the daily goal at that time.
typedef Activity = ({DateTime day, String lessonId, int goal});

typedef Streak = ({int days, int freezes});

/// A day on which the goal was met, or one a freeze covered.
enum DayMark { reached, saved }

const weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const maxFreezes = 2;
const activeDaysPerFreeze = 7;

/// The calendar date on this device, as midnight UTC so that a day is always
/// 24 hours long.
DateTime dayOf(DateTime at) {
  final local = at.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

String formatDay(DateTime day) => day.toIso8601String().substring(0, 10);

/// Reads "2026-01-31" as a [dayOf] value; refuses anything else.
DateTime parseDay(String text) {
  final day = DateTime.tryParse('${text}T00:00:00Z');
  // The library turns 31 February into 3 March instead of refusing it.
  if (day == null || formatDay(day) != text) {
    throw FormatException('bad day "$text"');
  }
  return day;
}

/// The range the database accepts as well.
bool isGoal(int goal) => goal >= 1 && goal <= 20;

/// Works out the streak up to [today]. [activity] holds a lesson at most once
/// per day; each of [boxDays], the days a reward box was opened, adds a freeze
/// from that day on.
Streak streakOf(
  Iterable<Activity> activity,
  DateTime today, [
  Iterable<DateTime> boxDays = const [],
]) {
  final (:days, :freezes, reached: _, marks: _) = _walk(
    activity,
    today,
    boxDays,
  );
  return (days: days, freezes: freezes);
}

/// The day on which the longest streak so far first became 1, 2, 3 and so on,
/// up to [today]. As long as the longest streak ever.
List<DateTime> streakRecordDays(
  Iterable<Activity> activity,
  DateTime today, [
  Iterable<DateTime> boxDays = const [],
]) => _walk(activity, today, boxDays).reached;

/// What last kept the streak going, a day of learning or a freeze; null
/// without a streak.
DayMark? streakMarkOf(
  Iterable<Activity> activity,
  DateTime today, [
  Iterable<DateTime> boxDays = const [],
]) {
  final (:days, :marks, freezes: _, reached: _) = _walk(
    activity,
    today,
    boxDays,
  );
  // _walk goes through the days in order, so the last mark is the newest.
  return days == 0 ? null : marks.values.last;
}

/// The marks of the week around [today], Monday first; null for a day without.
List<DayMark?> weekOf(
  Iterable<Activity> activity,
  DateTime today, [
  Iterable<DateTime> boxDays = const [],
]) {
  final marks = _walk(activity, today, boxDays).marks;
  return [
    for (var i = 1; i <= 7; i++)
      marks[today.add(Duration(days: i - today.weekday))],
  ];
}

({int days, int freezes, List<DateTime> reached, Map<DateTime, DayMark> marks})
_walk(Iterable<Activity> activity, DateTime today, Iterable<DateTime> boxDays) {
  final perDay = <DateTime, ({int done, int goal})>{};
  for (final a in activity) {
    // A clock that was set ahead leaves days that have not come yet.
    if (a.day.isAfter(today)) continue;
    final d = perDay[a.day];
    perDay[a.day] = (
      done: (d?.done ?? 0) + 1,
      goal: d == null || a.goal < d.goal ? a.goal : d.goal,
    );
  }

  final reached = <DateTime>[];
  final marks = <DateTime, DayMark>{};
  var days = 0, freezes = 0, towardsFreeze = 0, fromBoxes = 0;
  var day = perDay.keys.fold(today, (a, b) => a.isBefore(b) ? a : b);
  // A box's freeze waits while the storage is full.
  void takeFromBoxes() {
    final opened = boxDays.where((d) => !d.isAfter(day)).length;
    while (freezes < maxFreezes && fromBoxes < opened) {
      freezes++;
      fromBoxes++;
    }
  }

  for (; !day.isAfter(today); day = day.add(const Duration(days: 1))) {
    final d = perDay[day];
    if (d != null && d.done >= d.goal) {
      days++;
      marks[day] = DayMark.reached;
      if (days > reached.length) reached.add(day);
      if (++towardsFreeze == activeDaysPerFreeze) {
        towardsFreeze = 0;
        if (freezes < maxFreezes) freezes++;
      }
    } else if (day == today || days == 0) {
      // Today can still be finished, and there is no streak to save.
    } else {
      takeFromBoxes();
      if (freezes > 0) {
        freezes--;
        marks[day] = DayMark.saved;
      } else {
        days = 0;
      }
    }
    takeFromBoxes();
  }
  return (days: days, freezes: freezes, reached: reached, marks: marks);
}
