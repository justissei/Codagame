import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/stickers.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/news_dialog.dart';
import '../widgets/reward_box.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/summary_actions.dart';
import 'home_logic.dart';

/// Summary after a lesson: XP earned, then the next lesson or home. Once the
/// daily goal is met it says so, and going home becomes the main button. The
/// lesson that finishes a class leads to what the class brought instead.
class LessonDoneScreen extends StatefulWidget {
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
  State<LessonDoneScreen> createState() => _LessonDoneScreenState();
}

class _LessonDoneScreenState extends State<LessonDoneScreen> {
  Course get course => widget.course;
  Lesson get lesson => widget.lesson;
  Chapter get chapter => widget.chapter;
  bool get repeat => widget.repeat;
  ProgressStore get progress => widget.progress;
  AccountSync get account => widget.account;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final news = _news;
      if (news.isNotEmpty) showNews(context, news);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account]),
    builder: (context, _) => _summary(context),
  );

  /// What this lesson brought besides XP and keping. The badges of a finished
  /// class are on [ClassDoneScreen].
  List<News> get _news {
    final p = Theme.of(context).extension<Palette>()!;
    if (!progress.isDone(lesson.id)) return const [];
    final xp = progress.xpIn(course);
    final level = levelOf(xp);
    final before = repeat ? level : levelOf(xp - xpFor(lesson, progress));
    final tier = Tier.of(level);
    return [
      if (level > before)
        (
          picture: Icon(
            Icons.military_tech_outlined,
            size: 40,
            color: p.action,
          ),
          title: 'Naik ke level $level',
          note: tier == Tier.of(before)
              ? 'Rank-mu ${tier.title}.'
              : 'Rank-mu naik jadi ${tier.title}.',
        ),
      // Only the lesson that met today's goal made the streak longer.
      if (progress.doneToday == progress.goal)
        for (final s in StreakSticker.values)
          if (progress.streakReachedOn(s.days) == dayOf(progress.now) &&
              s.lastDay(progress) != null)
            (
              picture: CustomPaint(
                size: const Size.square(40),
                painter: StreakStickerPainter(s, p),
              ),
              title: 'Streak ${s.days} hari',
              note: '${s.boostName} bisa dimulai di Koleksi.',
            ),
      if (!repeat && lesson.isProject && !isFinished(chapter, progress))
        for (final s in Sticker.values)
          if (s.finished case ClassSticker(project: true, :final chapterId)
              when chapterId == chapter.id)
            (
              picture: StickerTile(s, size: 40),
              title: 'Badge "${s.title}"',
              note: 'Dari mini proyek ${chapter.title}.',
            ),
    ];
  }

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
    final classDone =
        !repeat && progress.isDone(lesson.id) && isFinished(chapter, progress);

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
                        const SizedBox(height: 4),
                        if (goalMet)
                          Text(
                            'Streak ${progress.streak.days} hari',
                            style: text.titleMedium,
                          )
                        else
                          Text(goalStatus(progress), style: text.bodySmall),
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
                        if (classDone)
                          FilledButton(
                            onPressed: () => context.pushReplacement(
                              classDoneUrl(chapter.id, byClass: widget.byClass),
                            ),
                            child: const Text('Lihat hasil kelas'),
                          )
                        else
                          SummaryActions(
                            chapter: chapter,
                            next: widget.next,
                            byClass: widget.byClass,
                            progress: progress,
                          ),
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
