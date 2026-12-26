import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/stickers.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/coin.dart';
import '../widgets/progress_bar.dart';
import '../widgets/row_group.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/summary_actions.dart';

/// Follows the summary of the lesson that finished a class: everything the
/// whole class brought.
class ClassDoneScreen extends StatelessWidget {
  const ClassDoneScreen({
    super.key,
    required this.course,
    required this.chapter,
    required this.next,
    required this.byClass,
    required this.progress,
    required this.account,
  });

  final Course course;
  final Chapter chapter;
  final Lesson? next;
  final bool byClass;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: Listenable.merge([progress, account]),
            // Fills the screen, and scrolls when large text does not fit.
            builder: (context, _) => CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _content(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final value = text.headlineSmall!;
    final xp = progress.xpIn(course);
    final level = levelOf(xp);
    final paid = [
      for (final l in chapter.lessons) progress.coinsForLesson(l.id),
    ];
    final badges = [
      for (final s in Sticker.values)
        if (s.finished?.chapterId == chapter.id && s.isOpen(course, progress))
          s,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        ...Rise.all([
          if (badges.isNotEmpty) ...[
            Center(
              child: ExcludeSemantics(
                child: StickerTile(badges.first, size: 112),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Semantics(
            header: true,
            child: Text(
              'Kelas ${chapter.title} selesai!',
              textAlign: TextAlign.center,
              style: text.headlineSmall,
            ),
          ),
          const SizedBox(height: 24),
          RowGroup(
            title: 'Yang kamu dapat dari kelas ini',
            footer: account.signedIn && paid.contains(null)
                ? Text(
                    account.failed || account.sessionEnded
                        ? 'Sebagian keping masuk waktu kamu online.'
                        : 'Sebagian keping masih dihitung.',
                  )
                : null,
            children: [
              ValueRow(
                leading: Icon(Icons.bolt_outlined, color: p.inkMuted),
                name: 'XP',
                value: CountUp(
                  chapter.lessons.fold(0, (sum, l) => sum + xpFor(l, progress)),
                  (n) => '+$n',
                  style: value,
                ),
              ),
              if (account.signedIn)
                ValueRow(
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: p.inkMuted,
                  ),
                  name: 'Keping',
                  value: Coins(
                    paid.nonNulls.fold(0, (sum, n) => sum + n),
                    style: value,
                  ),
                ),
              for (final s in badges)
                ValueRow(
                  leading: StickerTile(s, size: 24),
                  name: s.finished!.project ? 'Badge proyek' : 'Badge kelas',
                  value: Text(s.title, style: text.titleMedium),
                ),
              ValueRow(
                leading: Icon(Icons.military_tech_outlined, color: p.inkMuted),
                name: 'Levelmu sekarang',
                value: Text(
                  '$level, ${Tier.of(level).title}',
                  style: text.titleMedium,
                ),
              ),
            ],
          ),
        ]),
        const Spacer(),
        const SizedBox(height: 24),
        SummaryActions(
          chapter: chapter,
          next: next,
          byClass: byClass,
          progress: progress,
        ),
      ],
    );
  }
}
