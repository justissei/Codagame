import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/stickers.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import 'home_logic.dart';

/// Summary after a lesson: XP earned, then the next lesson or home. Once the
/// daily goal is met it says so, and going home becomes the main button. A
/// reward box that can be opened comes before both.
class LessonDoneScreen extends StatelessWidget {
  const LessonDoneScreen({
    super.key,
    required this.course,
    required this.lesson,
    required this.chapter,
    this.next,
    this.byClass = false,
    this.repeat = false,
    required this.progress,
    required this.account,
  });

  final Course course;
  final Lesson lesson;
  final Chapter chapter;
  final Lesson? next;

  /// Opened from its class, not from the roadmap.
  final bool byClass;

  /// Finished before, so this time earned no XP.
  final bool repeat;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account]),
    builder: (context, _) => _summary(context),
  );

  /// Its double XP may last one more day only, so it is worth a line.
  bool _earnedToday(StreakSticker s) =>
      progress.streakReachedOn(s.days) == dayOf(progress.now) &&
      s.lastDay(progress) != null;

  /// What this lesson's XP did to the level; null when it stayed the same.
  String? get _levelUp {
    if (repeat || !progress.isDone(lesson.id)) return null;
    final xp = totalXp(course, progress);
    final before = levelOf(xp - xpFor(lesson, progress));
    final level = levelOf(xp);
    if (level == before) return null;
    final tier = Tier.of(level);
    return tier == Tier.of(before)
        ? 'Naik ke level $level!'
        : 'Naik ke level $level! Sekarang kamu ${tier.title}, dan stikernya '
              'terbuka di Koleksi.';
  }

  /// The stickers that this lesson was the last thing missing for.
  Iterable<ClassSticker> get _classStickers => repeat
      ? const []
      : ClassSticker.values.where(
          (s) =>
              s.chapterId == chapter.id &&
              (!s.project || lesson.isProject) &&
              s.isOpen(course, progress),
        );

  /// What the account paid, or why that is not known yet. Nothing for a guest.
  List<String> get _coins {
    if (!account.signedIn) return const [];
    final paid = progress.coinsForLesson(lesson.id);
    final forGoal = progress.doneToday == progress.goal
        ? progress.coinsForGoal
        : null;
    return [
      if (!repeat)
        paid != null
            ? '+$paid keping'
            : account.failed || account.sessionEnded
            ? 'Kepingnya masuk waktu kamu online.'
            : 'Menghitung keping...',
      if (forGoal != null) '+$forGoal keping dari target harian',
    ];
  }

  Widget _summary(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final goalMet = progress.goalMet;
    final home = ('Balik ke beranda', () => context.go('/'));
    (String, VoidCallback) onward(String label) => (
      label,
      () => context.pushReplacement(lessonUrl(next!.id, byClass: byClass)),
    );
    // The first is the main button.
    final actions = [
      if (boxStateOf(chapter, progress) == BoxState.ready)
        ('Buka kotak hadiah', () => context.push('/reward/${chapter.id}')),
      if (goalMet) ...[
        home,
        if (next != null) onward('Satu lagi'),
      ] else ...[
        if (next != null) onward('Pelajaran berikutnya'),
        home,
      ],
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // Fills the screen, and scrolls when large text does not fit.
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        Semantics(
                          header: true,
                          child: Text(
                            goalMet
                                ? 'Cukup untuk hari ini!'
                                : 'Pelajaran selesai!',
                            style: text.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(lesson.title, style: text.bodyMedium),
                        const SizedBox(height: 4),
                        if (repeat)
                          Text(
                            'Pelajaran ini sudah pernah selesai, '
                            'jadi XP-mu tetap.',
                            style: text.bodySmall,
                          )
                        else
                          Text(
                            '+${xpFor(lesson, progress)} XP'
                            '${isDoubled(lesson.id, progress) ? ', dobel' : ''}',
                            style: text.titleMedium,
                          ),
                        for (final line in _coins) ...[
                          const SizedBox(height: 4),
                          Text(line, style: text.bodyMedium),
                        ],
                        if (_levelUp case final news?) ...[
                          const SizedBox(height: 4),
                          Text(news, style: text.bodyMedium),
                        ],
                        const SizedBox(height: 4),
                        if (goalMet)
                          Text(
                            'Streak ${progress.streak.days} hari',
                            style: text.titleMedium,
                          )
                        else
                          Text(goalStatus(progress), style: text.bodySmall),
                        for (final s in StreakSticker.values)
                          if (_earnedToday(s)) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Stiker "${s.stickerName}" didapat. '
                              '${s.boostName} bisa dimulai di Koleksi.',
                              style: text.bodyMedium,
                            ),
                          ],
                        for (final s in _classStickers) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Stiker "${s.title}" didapat.',
                            style: text.bodyMedium,
                          ),
                        ],
                        const Spacer(),
                        if (account.available && !account.signedIn)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Progresmu baru ada di perangkat ini.',
                                    style: text.bodySmall,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => context.push('/auth'),
                                  child: const Text('Masuk'),
                                ),
                              ],
                            ),
                          ),
                        for (final (i, (label, act)) in actions.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          if (i == 0 && (goalMet || actions.length > 1))
                            FilledButton(onPressed: act, child: Text(label))
                          else
                            TextButton(onPressed: act, child: Text(label)),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
