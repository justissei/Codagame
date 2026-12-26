import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/content.dart';
import '../logic/learner.dart';
import '../logic/reminder.dart' as reminders;
import '../logic/rewards.dart';
import '../logic/streak.dart';

const _key = 'progress_v2';
const _oldKey = 'completed_lessons_v1';
const _draftKey = 'draft_';

const _maxName = 50;

/// How long a profile's description may be, on the account too.
const maxBio = 150;

/// How many stickers a profile shows.
const maxShownStickers = 4;

/// A name as the account takes it: at most 50 characters, counted like the
/// server does.
String cleanName(String name) =>
    String.fromCharCodes(name.trim().runes.take(_maxName)).trim();

/// One finished lesson. [completedAt] is UTC.
typedef LessonRecord = ({String lessonId, DateTime completedAt});

/// A reward taken: a box opened or a double XP started. [at] is UTC.
typedef EarnedReward = ({String id, DateTime at});

/// A class whose exam was passed instead of its lessons. [at] is UTC.
typedef ClassSkip = ({String classId, DateTime at});

/// Coins that came in or went out: for a lesson, for a day's goal, or for a
/// thing bought, when [amount] is below zero.
typedef CoinEntry = ({String kind, String ref, int amount});

typedef _Saved = ({DateTime at, bool sent});
typedef _Activity =
    Map<(DateTime day, String lessonId), ({int goal, bool sent})>;

/// A description as the account takes it: on one line, at most [maxBio] long.
String cleanBio(String bio) => String.fromCharCodes(
  bio.trim().replaceAll(RegExp(r'\s+'), ' ').runes.take(maxBio),
).trim();

/// What the profile says besides the name and photo. [role] is the name of a
/// role or null, [stickers] the names of the chosen ones with commas between.
typedef About = ({String? role, String bio, String stickers});

const About noAbout = (role: null, bio: '', stickers: '');

/// Everything in the saved file.
typedef _Data = ({
  String? owner,
  Map<String, _Saved> lessons,
  _Activity activity,
  int goal,
  bool goalSent,
  Map<String, _Saved> rewards,
  Map<String, _Saved> skips,
  String? editorTheme,
  String? photo,
  bool photoSent,
  String? frame,
  bool frameSent,
  About about,
  bool aboutSent,
  Map<(String kind, String ref), int> coins,
  String? roadmap,
  List<String> recent,
  Set<String> seenClasses,
  String name,
  bool nameSent,
  int? reminder,
  int best,
});

/// Finished lessons, the days they were done, the rewards taken and the
/// learner's settings on this device, and which of it the account does not have
/// yet. The screens read from here, never from the network.
class ProgressStore extends ChangeNotifier implements Learner {
  ProgressStore._(this._prefs, this._now, [_Data? data])
    : _owner = data?.owner,
      _lessons = data?.lessons ?? {},
      _activity = data?.activity ?? {},
      _goal = data?.goal ?? 1,
      _goalSent = data?.goalSent ?? true,
      _rewards = data?.rewards ?? {},
      _skips = data?.skips ?? {},
      _editorTheme = data?.editorTheme,
      _photo = data?.photo,
      _photoSent = data?.photoSent ?? true,
      _frame = data?.frame,
      _frameSent = data?.frameSent ?? true,
      _about = data?.about ?? noAbout,
      _aboutSent = data?.aboutSent ?? true,
      _coins = data?.coins ?? {},
      _roadmap = data?.roadmap,
      _recent = data?.recent ?? [],
      _seenClasses = data?.seenClasses ?? {},
      _name = data?.name ?? '',
      _nameSent = data?.nameSent ?? true,
      _reminder = data?.reminder,
      _best = data?.best ?? 0;

  static Future<ProgressStore> load({
    DateTime Function() now = DateTime.now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final at = now().toUtc();
      final old = prefs.getStringList(_oldKey);
      final store = ProgressStore._(prefs, now);
      if (old != null) {
        // No activity: this format did not say when a lesson was finished.
        store._lessons.addAll({
          for (final id in old) id: (at: at, sent: false),
        });
        await store._save();
        await prefs.remove(_oldKey);
      }
      return store;
    }
    try {
      return ProgressStore._(prefs, now, _parse(raw));
    } on FormatException catch (e) {
      debugPrint('Saved progress is unreadable: $e');
      await prefs.setString('${_key}_bad', raw);
      return ProgressStore._(prefs, now);
    }
  }

  static _Data _parse(String raw) {
    final json = jsonDecode(raw);
    if (json case {
      'owner': final String? owner,
      'lessons': final Map<String, Object?> rawLessons,
    }) {
      final lessons = {
        for (final MapEntry(:key, :value) in rawLessons.entries)
          key: _parseSaved(value, 'lesson "$key"'),
      };
      // Saved before there were streaks: the finish times tell the days.
      if (!json.containsKey('activity')) {
        return (
          owner: owner,
          lessons: lessons,
          activity: {
            for (final MapEntry(:key, :value) in lessons.entries)
              (dayOf(value.at), key): (goal: 1, sent: false),
          },
          goal: 1,
          goalSent: true,
          rewards: {},
          skips: {},
          editorTheme: null,
          photo: null,
          photoSent: true,
          frame: null,
          frameSent: true,
          about: noAbout,
          aboutSent: true,
          coins: {},
          roadmap: null,
          recent: [],
          seenClasses: {},
          name: '',
          nameSent: true,
          reminder: null,
          best: 0,
        );
      }
      if (json
          case {
            'activity': final List<Object?> activity,
            'goal': final int goal,
            'goalSent': final bool goalSent,
          }
          when isGoal(goal)) {
        return (
          owner: owner,
          lessons: lessons,
          activity: Map.fromEntries(activity.map(_parseActivity)),
          goal: goal,
          goalSent: goalSent,
          rewards: _parseRewards(json['boxes'], lessons),
          // Missing in files from before there were exams.
          skips: switch (json['skips']) {
            null => {},
            final Map<String, Object?> skips => {
              for (final MapEntry(:key, :value) in skips.entries)
                key: _parseSaved(value, 'skip "$key"'),
            },
            _ => throw const FormatException('bad skips'),
          },
          editorTheme: switch (json['editorTheme']) {
            final String? theme => theme,
            _ => throw const FormatException('bad editor theme'),
          },
          photo: switch (json['photo']) {
            final String? photo => photo,
            _ => throw const FormatException('bad photo'),
          },
          // Missing in files from when a photo stayed on the device.
          photoSent: switch (json['photoSent']) {
            final bool sent => sent,
            _ => json['photo'] == null,
          },
          // Missing in files from before there were coins.
          frame: switch (json['frame']) {
            final String? frame => frame,
            _ => throw const FormatException('bad frame'),
          },
          frameSent: json['frameSent'] != false,
          // Missing in files from before there was a profile.
          about: switch (json['about']) {
            null => noAbout,
            {
              'role': final String? role,
              'bio': final String bio,
              'stickers': final String stickers,
            } =>
              (role: role, bio: bio, stickers: stickers),
            _ => throw const FormatException('bad profile'),
          },
          aboutSent: json['aboutSent'] != false,
          coins: switch (json['coins']) {
            null => {},
            final List<Object?> coins => Map.fromEntries(coins.map(_parseCoin)),
            _ => throw const FormatException('bad coins'),
          },
          // Missing in files from before a roadmap was chosen.
          roadmap: switch (json['roadmap']) {
            null => null,
            final String roadmap => roadmap,
            _ => throw const FormatException('bad roadmap'),
          },
          recent: _parseStrings(json['recent'], 'recent'),
          seenClasses: _parseStrings(json['seenClasses'], 'seen').toSet(),
          // Missing in files from before there were names and reminders.
          name: switch (json['name'] ?? '') {
            final String name => name,
            _ => throw const FormatException('bad name'),
          },
          nameSent: json['nameSent'] != false,
          reminder: switch (json['reminder']) {
            null => null,
            final int minutes when minutes >= 0 && minutes < 24 * 60 => minutes,
            _ => throw const FormatException('bad reminder'),
          },
          best: switch (json['best'] ?? 0) {
            final int best when best >= 0 => best,
            _ => throw const FormatException('bad best streak'),
          },
        );
      }
    }
    throw const FormatException('bad progress file');
  }

  static _Saved _parseSaved(Object? json, String what) => switch (json) {
    {'at': final String at, 'sent': final bool sent} => (
      at: DateTime.parse(at).toUtc(),
      sent: sent,
    ),
    _ => throw FormatException('bad $what'),
  };

  /// Empty when it is missing, as in older files.
  static List<String> _parseStrings(Object? json, String what) =>
      switch (json) {
        null => [],
        final List<Object?> all => [
          for (final one in all)
            one is String ? one : throw FormatException('bad $what'),
        ],
        _ => throw FormatException('bad $what'),
      };

  static MapEntry<(DateTime, String), ({int goal, bool sent})> _parseActivity(
    Object? row,
  ) => switch (row) {
    {
      'day': final String day,
      'lesson': final String lesson,
      'goal': final int goal,
      'sent': final bool sent,
    }
        when isGoal(goal) =>
      MapEntry((parseDay(day), lesson), (goal: goal, sent: sent)),
    _ => throw FormatException('bad activity $row'),
  };

  static MapEntry<(String, String), int> _parseCoin(Object? row) =>
      switch (row) {
        {
          'kind': final String kind,
          'ref': final String ref,
          'amount': final int amount,
        } =>
          MapEntry((kind, ref), amount),
        _ => throw FormatException('bad coin entry $row'),
      };

  /// Missing in files from before there were reward boxes.
  static Map<String, _Saved> _parseRewards(
    Object? json,
    Map<String, _Saved> lessons,
  ) => switch (json) {
    null => {},
    final Map<String, Object?> rewards => {
      for (final MapEntry(:key, :value) in rewards.entries)
        key: switch (value) {
          {'at': final String at, 'sent': final bool sent} => (
            at: DateTime.parse(at).toUtc(),
            sent: sent,
          ),
          // Saved before boxes had a time: the chapter's last lesson tells it,
          // until the account does.
          final bool sent => (
            at: lessons.entries
                .where((l) => l.key.startsWith('$key/'))
                .map((l) => l.value.at)
                .fold(
                  DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
                  (a, b) => b.isAfter(a) ? b : a,
                ),
            sent: sent,
          ),
          _ => throw FormatException('bad reward "$key"'),
        },
    },
    _ => throw const FormatException('bad rewards'),
  };

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Map<String, _Saved> _lessons;
  final _Activity _activity;
  int _goal;
  bool _goalSent;

  /// Opened boxes by chapter id, and started double XP by its own id.
  final Map<String, _Saved> _rewards;

  /// Passed exams by class id.
  final Map<String, _Saved> _skips;
  String? _editorTheme;
  String? _photo;
  bool _photoSent;
  String? _frame;
  bool _frameSent;
  About _about;
  bool _aboutSent;

  /// The account's own book, as far as it is known here.
  final Map<(String kind, String ref), int> _coins;
  String? _roadmap;
  List<String> _recent;
  Set<String> _seenClasses;
  String _name;
  bool _nameSent;
  int? _reminder;

  /// The longest streak before the account's days or rewards last came in.
  int _best;
  String? _owner;

  /// The account this progress belongs to; null for a guest.
  String? get owner => _owner;

  @override
  Set<String> get done => Set.unmodifiable(_lessons.keys);

  @override
  bool isDone(String lessonId) => _lessons.containsKey(lessonId);

  /// When the lesson was first finished, in UTC.
  DateTime? finishedAt(String lessonId) => _lessons[lessonId]?.at;

  List<LessonRecord> get unsent => [
    for (final MapEntry(:key, :value) in _lessons.entries)
      if (!value.sent) (lessonId: key, completedAt: value.at),
  ];

  List<Activity> get unsentActivity => [
    for (final MapEntry(key: (day, id), :value) in _activity.entries)
      if (!value.sent) (day: day, lessonId: id, goal: value.goal),
  ];

  /// How many lessons a day the learner aims for.
  int get goal => _goal;

  /// The goal the account does not have yet; null when it does.
  int? get unsentGoal => _goalSent ? null : _goal;

  DateTime get now => _now();

  DateTime get _today => dayOf(_now());

  /// Different lessons done today, repeats included.
  @override
  int xpIn(Course course) => course.lessons
      .where((l) => isDone(l.id))
      .fold(0, (sum, l) => sum + xpFor(l, this));

  int get doneToday {
    final today = _today;
    return _activity.keys.where((key) => key.$1 == today).length;
  }

  bool get goalMet => doneToday >= _goal;

  /// Every lesson finished on every day, repeats on other days included.
  Iterable<Activity> get activity => [
    for (final MapEntry(key: (day, id), :value) in _activity.entries)
      (day: day, lessonId: id, goal: value.goal),
  ];

  Iterable<DateTime> get _boxDays => [
    for (final id in openedBoxes) dayOf(_rewards[id]!.at),
  ];

  Streak get streak => streakOf(activity, _today, _boxDays);

  DayMark? get streakMark => streakMarkOf(activity, _today, _boxDays);

  /// This week's days, Monday first.
  List<DayMark?> get week => weekOf(activity, _today, _boxDays);

  /// The longest streak ever, which never goes down on this device.
  @override
  int get bestStreak =>
      max(_best, streakRecordDays(activity, _today, _boxDays).length);

  /// The day the longest streak first became [days]; null when the days known
  /// here don't add up to it.
  DateTime? streakReachedOn(int days) =>
      streakRecordDays(activity, _today, _boxDays).elementAtOrNull(days - 1);

  /// Rebuilds what depends on the date; the app may stay open past midnight.
  void refreshDay() => notifyListeners();

  /// Records the lesson for today. Repeating one keeps its first finish time.
  Future<void> markDone(String lessonId) async {
    final now = _now();
    final today = (dayOf(now), lessonId);
    if (isDone(lessonId) && _activity.containsKey(today)) return;
    _lessons.putIfAbsent(lessonId, () => (at: now.toUtc(), sent: false));
    _activity.putIfAbsent(today, () => (goal: _goal, sent: false));
    await _changed();
  }

  Future<void> setGoal(int goal) async {
    if (goal == _goal) return;
    _changeGoal(goal);
    _goalSent = false;
    await _changed();
  }

  /// A lower goal also counts for what was done today.
  void _changeGoal(int goal) {
    _goal = goal;
    final today = _today;
    _activity.updateAll(
      (key, saved) => key.$1 == today && saved.goal > goal
          ? (goal: goal, sent: false)
          : saved,
    );
  }

  /// Ties the progress to an account. A guest's progress moves along; another
  /// account's progress is dropped.
  Future<void> adopt(String userId) async {
    if (_owner == userId) return;
    if (_owner != null) _reset();
    _owner = userId;
    await _changed();
  }

  Future<void> markSent(Iterable<String> lessonIds) async {
    var changed = false;
    for (final id in lessonIds) {
      final saved = _lessons[id];
      if (saved == null || saved.sent) continue;
      _lessons[id] = (at: saved.at, sent: true);
      changed = true;
    }
    if (changed) await _changed();
  }

  /// Takes over the account's lessons. Its finish times win, because they
  /// decide which lessons earned double XP on every device.
  Future<void> mergeRemote(List<LessonRecord> rows) async {
    var changed = false;
    for (final row in rows) {
      final merged = (at: row.completedAt, sent: true);
      if (_lessons[row.lessonId] == merged) continue;
      _lessons[row.lessonId] = merged;
      changed = true;
    }
    if (changed) await _changed();
  }

  Future<void> markActivitySent(Iterable<Activity> rows) async {
    var changed = false;
    for (final row in rows) {
      final key = (row.day, row.lessonId);
      // Lowering the goal meanwhile makes it unsent again.
      if (_activity[key] != (goal: row.goal, sent: false)) continue;
      _activity[key] = (goal: row.goal, sent: true);
      changed = true;
    }
    if (changed) await _changed();
  }

  /// Joins the account's days with the ones here. The lowest goal counts, and
  /// for today that includes a goal the account does not have yet.
  Future<void> mergeActivity(List<Activity> rows) async {
    // An older day moves the freezes, which can shorten a streak already shown.
    _best = bestStreak;
    final today = _today;
    var changed = false;
    for (final row in rows) {
      final key = (row.day, row.lessonId);
      final here = _activity[key];
      final lowest = [
        row.goal,
        ?here?.goal,
        if (!_goalSent && row.day == today) _goal,
      ].reduce(min);
      final merged = (goal: lowest, sent: lowest == row.goal);
      if (merged == here) continue;
      _activity[key] = merged;
      changed = true;
    }
    if (changed) await _changed();
  }

  Future<void> markGoalSent(int goal) async {
    if (unsentGoal != goal) return;
    _goalSent = true;
    await _changed();
  }

  /// Takes over the account's goal, unless it was changed here since.
  Future<void> mergeGoal(int goal) async {
    if (!_goalSent || goal == _goal) return;
    _changeGoal(goal);
    await _changed();
  }

  /// Chapters whose reward box was opened.
  @override
  Set<String> get openedBoxes => {
    for (final id in _rewards.keys)
      if (Reward.of(id) != null) id,
  };

  /// When the reward was taken, in UTC; null when it was not.
  DateTime? rewardAt(String id) => _rewards[id]?.at;

  List<EarnedReward> get unsentRewards => [
    for (final MapEntry(:key, :value) in _rewards.entries)
      if (!value.sent) (id: key, at: value.at),
  ];

  /// Opens a box or starts a double XP, once.
  Future<void> claim(String rewardId) async {
    if (_rewards.containsKey(rewardId)) return;
    _rewards[rewardId] = (at: _now().toUtc(), sent: false);
    await _changed();
  }

  /// Takes over what the account has, which includes what was just sent. Its
  /// time wins, so that every device counts the same.
  Future<void> mergeRewards(Iterable<EarnedReward> rows) async {
    final news = {
      for (final row in rows)
        if (_rewards[row.id] != (at: row.at, sent: true))
          row.id: (at: row.at, sent: true),
    };
    if (news.isEmpty) return;
    // Another opening day moves the freezes, like in [mergeActivity].
    _best = bestStreak;
    _rewards.addAll(news);
    await _changed();
  }

  /// The classes whose exam was passed. Their lessons are open, but not done.
  Set<String> get skipped => Set.unmodifiable(_skips.keys);

  List<ClassSkip> get unsentSkips => [
    for (final MapEntry(:key, :value) in _skips.entries)
      if (!value.sent) (classId: key, at: value.at),
  ];

  Future<void> passExam(String classId) async {
    if (_skips.containsKey(classId)) return;
    _skips[classId] = (at: _now().toUtc(), sent: false);
    await _changed();
  }

  /// Takes over what the account has, which includes what was just sent.
  Future<void> mergeSkips(Iterable<ClassSkip> rows) async {
    final news = {
      for (final row in rows)
        if (_skips[row.classId] != (at: row.at, sent: true))
          row.classId: (at: row.at, sent: true),
    };
    if (news.isEmpty) return;
    _skips.addAll(news);
    await _changed();
  }

  /// The id of the editor theme in use; null for the standard one. Kept on this
  /// device only.
  String? get editorTheme => _editorTheme;

  Future<void> setEditorTheme(String? id) async {
    if (id == _editorTheme) return;
    _editorTheme = id;
    await _changed();
  }

  /// The title of the chosen roadmap; null before the first choice. Kept on
  /// this device only, like [recent].
  String? get roadmap => _roadmap;

  Future<void> setRoadmap(String title) async {
    if (title == _roadmap) return;
    _roadmap = title;
    await _changed();
  }

  /// Where lessons were opened from, the last one first.
  List<String> get recent => List.unmodifiable(_recent);

  Future<void> visited(String place) async {
    if (_recent.firstOrNull == place) return;
    _recent = [place, ..._recent.where((p) => p != place)].take(4).toList();
    await _changed();
  }

  /// The new classes that were on screen in Kelas. On this device only.
  Set<String> get seenClasses => Set.unmodifiable(_seenClasses);

  Future<void> sawClasses(Iterable<String> ids) async {
    if (_seenClasses.containsAll(ids)) return;
    _seenClasses = {..._seenClasses, ...ids};
    await _changed();
  }

  /// The name of the sticker used as profile photo; null for none.
  @override
  String? get photo => _photo;

  /// Whether the account has [photo] too.
  bool get photoSent => _photoSent;

  Future<void> setPhoto(String? sticker) async {
    if (sticker == _photo) return;
    _photo = sticker;
    _photoSent = false;
    await _changed();
  }

  Future<void> markPhotoSent(String? sticker) async {
    if (_photoSent || _photo != sticker) return;
    _photoSent = true;
    await _changed();
  }

  /// Takes over the account's photo, unless it was changed here since.
  Future<void> mergePhoto(String? sticker) async {
    if (!_photoSent || sticker == _photo) return;
    _photo = sticker;
    await _changed();
  }

  /// The name of the frame around the profile photo; null for none.
  @override
  String? get frame => _frame;

  /// Whether the account has [frame] too.
  bool get frameSent => _frameSent;

  Future<void> setFrame(String? frame) async {
    if (frame == _frame) return;
    _frame = frame;
    _frameSent = false;
    await _changed();
  }

  Future<void> markFrameSent(String? frame) async {
    if (_frameSent || _frame != frame) return;
    _frameSent = true;
    await _changed();
  }

  /// Takes over the account's frame, unless it was changed here since.
  Future<void> mergeFrame(String? frame) async {
    if (!_frameSent || frame == _frame) return;
    _frame = frame;
    await _changed();
  }

  @override
  About get about => _about;

  /// Whether the account has [about] too.
  bool get aboutSent => _aboutSent;

  Future<void> setAbout(About about) async {
    if (about == _about) return;
    _about = about;
    _aboutSent = false;
    await _changed();
  }

  Future<void> markAboutSent(About about) async {
    if (_aboutSent || _about != about) return;
    _aboutSent = true;
    await _changed();
  }

  /// Takes over what the account says, unless it was changed here since.
  Future<void> mergeAbout(About about) async {
    if (!_aboutSent || about == _about) return;
    _about = about;
    await _changed();
  }

  /// The balance, as the account last told it.
  int get coins => _coins.values.fold(0, (sum, amount) => sum + amount);

  /// What the lesson paid; null while the account has not said.
  int? coinsForLesson(String lessonId) => _coins[('lesson', lessonId)];

  /// What today's goal paid, likewise.
  int? get coinsForGoal => _coins[('goal', formatDay(_today))];

  @override
  bool owns(String itemId) => _coins.containsKey(('purchase', itemId));

  /// Adds what the account has. An entry never changes or goes away there, so
  /// an answer that comes in late does no harm.
  Future<void> mergeCoins(Iterable<CoinEntry> rows) async {
    final before = _coins.length;
    for (final row in rows) {
      _coins[(row.kind, row.ref)] = row.amount;
    }
    if (_coins.length != before) await _changed();
  }

  /// What to call the learner; empty when they gave no name.
  @override
  String get name => _name;

  /// The name the account does not have yet; null when it does.
  String? get unsentName => _nameSent ? null : _name;

  Future<void> setName(String name) async {
    final clean = cleanName(name);
    if (clean == _name) return;
    _name = clean;
    _nameSent = false;
    await _changed();
  }

  Future<void> markNameSent(String name) async {
    if (unsentName != name) return;
    _nameSent = true;
    await _changed();
  }

  /// Takes over the account's name, unless it was changed here since.
  Future<void> mergeName(String name) async {
    if (!_nameSent || name == _name) return;
    _name = name;
    await _changed();
  }

  /// When to remind, in minutes from midnight; null when it is off. Kept on
  /// this device only.
  int? get reminder => _reminder;

  List<DateTime> get reminderTimes => switch (_reminder) {
    null => const [],
    final minutes => reminders.reminderTimes(_now(), minutes, goalMet: goalMet),
  };

  Future<void> setReminder(int? minutes) async {
    if (minutes == _reminder) return;
    _reminder = minutes;
    await _changed();
  }

  void _reset() {
    _lessons.clear();
    _activity.clear();
    _goal = 1;
    _goalSent = true;
    _rewards.clear();
    _skips.clear();
    _editorTheme = null;
    _photo = null;
    _photoSent = true;
    _frame = null;
    _frameSent = true;
    _about = noAbout;
    _aboutSent = true;
    _coins.clear();
    _roadmap = null;
    _recent = [];
    _seenClasses = {};
    _name = '';
    _nameSent = true;
    _reminder = null;
    _best = 0;
    for (final key in _prefs.getKeys()) {
      if (key.startsWith(_draftKey)) unawaited(_prefs.remove(key));
    }
  }

  /// The code last written for a mini project; stays on this device.
  String? draftOf(String lessonId) => _prefs.getString('$_draftKey$lessonId');

  Future<void> saveDraft(String lessonId, String code) =>
      _prefs.setString('$_draftKey$lessonId', code);

  Future<void> clear() async {
    _reset();
    _owner = null;
    await _changed();
  }

  Future<void> _changed() {
    notifyListeners();
    return _save();
  }

  Future<void> _save() => _prefs.setString(
    _key,
    jsonEncode({
      'owner': _owner,
      'lessons': {
        for (final MapEntry(:key, :value) in _lessons.entries)
          key: {'at': value.at.toIso8601String(), 'sent': value.sent},
      },
      'activity': [
        for (final MapEntry(key: (day, id), :value) in _activity.entries)
          {
            'day': formatDay(day),
            'lesson': id,
            'goal': value.goal,
            'sent': value.sent,
          },
      ],
      'goal': _goal,
      'goalSent': _goalSent,
      'boxes': {
        for (final MapEntry(:key, :value) in _rewards.entries)
          key: {'at': value.at.toIso8601String(), 'sent': value.sent},
      },
      'skips': {
        for (final MapEntry(:key, :value) in _skips.entries)
          key: {'at': value.at.toIso8601String(), 'sent': value.sent},
      },
      'editorTheme': _editorTheme,
      'photo': _photo,
      'photoSent': _photoSent,
      'frame': _frame,
      'frameSent': _frameSent,
      'about': {
        'role': _about.role,
        'bio': _about.bio,
        'stickers': _about.stickers,
      },
      'aboutSent': _aboutSent,
      'coins': [
        for (final MapEntry(key: (kind, ref), :value) in _coins.entries)
          {'kind': kind, 'ref': ref, 'amount': value},
      ],
      'roadmap': _roadmap,
      'recent': _recent,
      'seenClasses': [..._seenClasses],
      'name': _name,
      'nameSent': _nameSent,
      'reminder': _reminder,
      'best': _best,
    }),
  );
}
