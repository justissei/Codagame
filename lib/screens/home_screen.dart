import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/forum.dart';
import '../logic/reminder.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/catch_badge.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';
import '../widgets/progress_bar.dart';
import '../widgets/tap_row.dart';
import '../widgets/week_tiles.dart';
import 'home_logic.dart';

/// Beranda: what to do now, how it is going, and the ways to the rest. On one
/// screen of an ordinary phone, so it can be taken in at a glance.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
    required this.forum,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;
  final Forum forum;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: Listenable.merge([progress, account, forum]),
            builder: (context, _) => _content(context),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    final news = forum.news
        ? (
            icon: Icons.forum_outlined,
            text: 'Ada balasan baru di forum',
            url: '/forum?part=question',
            isTab: false,
          )
        : homeNews(course, progress);
    final again = oldestLesson(course, progress);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: Rise.all([
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: progress.name.isEmpty
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Kodelima', style: text.headlineSmall),
                      )
                    : Text(
                        'Halo, ${progress.name}',
                        style: text.headlineSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
            if (account.available) ...[
              const SizedBox(width: 12),
              IconButton(
                tooltip: forum.news ? 'Forum, ada balasan baru' : 'Forum',
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(48),
                  backgroundColor: p.surface,
                  foregroundColor: p.ink,
                ),
                icon: forum.news
                    ? const Badge(
                        backgroundColor: Colors.transparent,
                        padding: EdgeInsets.zero,
                        largeSize: 10,
                        label: CatchBadge(),
                        child: Icon(Icons.forum_outlined),
                      )
                    : const Icon(Icons.forum_outlined),
                onPressed: () => context.push('/forum'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Panel(child: _next(context)),
        const SizedBox(height: 12),
        // Large text would break their words in two side by side.
        if (MediaQuery.textScalerOf(context).scale(10) > 15) ...[
          _goal(context),
          const SizedBox(height: 12),
          _streak(context),
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(child: _goal(context)),
                Expanded(child: _streak(context)),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _week(context),
        if (news != null) ...[
          const SizedBox(height: 12),
          TapCard(
            label: news.text,
            onTap: () =>
                news.isTab ? context.go(news.url) : context.push(news.url),
            child: Row(
              spacing: 12,
              children: [
                Icon(news.icon),
                Expanded(child: Text(news.text, style: text.bodyMedium)),
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context).extension<Palette>()!.inkMuted,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (account.available)
                _link(
                  context,
                  Icons.help_outline,
                  'Tanya',
                  () => context.push('/forum?part=question'),
                  label: 'Tanya di forum',
                ),
              if (again != null)
                _link(
                  context,
                  Icons.replay,
                  'Ulangi',
                  () => context.push(lessonUrl(again.id)),
                  label: 'Ulangi pelajaran ${again.title}',
                ),
              if (account.available)
                _link(
                  context,
                  Icons.storefront_outlined,
                  'Toko',
                  () => context.go('/rewards?part=shop'),
                ),
              _link(
                context,
                Icons.route_outlined,
                'Jalur',
                () => context.go('/path'),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  /// The one thing to do.
  Widget _next(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final next = nextLesson(course, progress);
    if (next == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Semua pelajaran yang ada sudah selesai',
              style: text.titleMedium,
            ),
          ),
          Text(
            'Pelajaran baru segera hadir. Mengulang pelajaran juga dihitung '
            'untuk target harianmu.',
            style: text.bodySmall,
          ),
        ],
      );
    }
    final chapter = currentChapter(course, progress);
    final done = chapter.lessons.where((l) => progress.isDone(l.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Ends(
            Text(chapter.title, style: text.titleMedium),
            CountUp(
              done,
              (n) => '$n dari ${chapter.lessons.length}',
              style: text.bodySmall,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ProgressBar(progressOf(chapter, progress.done)),
        const SizedBox(height: 12),
        Text('${next.title} · ${next.minutes} menit', style: text.bodyMedium),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => context.push(lessonUrl(next.id)),
          child: Text(
            needsLogin(course, next.id, account)
                ? 'Masuk untuk lanjut'
                : 'Lanjutkan pelajaran',
          ),
        ),
      ],
    );
  }

  Widget _goal(BuildContext context) => _figure(
    context,
    icon: Icons.flag_outlined,
    title: 'Target hari ini',
    count: progress.doneToday,
    words: (n) => '$n dari ${progress.goal}',
    note: switch (progress.reminder) {
      _ when progress.goalMet => 'Tercapai',
      final at? => 'Pengingat ${clock(at)}',
      null => 'pelajaran',
    },
    opens: 'Ubah target',
    onTap: () => context.push('/settings/learning'),
  );

  Widget _streak(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final (:days, :freezes) = progress.streak;
    final (icon, color, note) = switch (progress.streakMark) {
      DayMark.reached => (
        Icons.local_fire_department,
        p.flame,
        freezes > 0 ? '$freezes pelindung' : 'Masih jalan',
      ),
      DayMark.saved => (Icons.ac_unit, p.ice, 'Dijaga pelindung'),
      null => (Icons.local_fire_department, p.inkMuted, 'Belum mulai'),
    };
    return _figure(
      context,
      icon: icon,
      color: color,
      title: 'Streak',
      count: days,
      words: (n) => '$n hari',
      note: note,
      opens: 'Lihat kalender',
      onTap: () => _openCalendar(context),
    );
  }

  /// A number to look for, with what it is about above and below it.
  Widget _figure(
    BuildContext context, {
    required IconData icon,
    Color? color,
    required String title,
    required int count,
    required String Function(int) words,
    required String note,
    required String opens,
    required VoidCallback onTap,
  }) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    return TapCard(
      label: '$title: ${words(count)}, $note. $opens',
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            spacing: 4,
            children: [
              Icon(icon, size: 20, color: color ?? p.inkMuted),
              Expanded(child: Text(title, style: text.bodySmall)),
            ],
          ),
          CountUp(count, words, style: text.headlineSmall),
          Text(note, style: text.bodySmall),
        ],
      ),
    );
  }

  Widget _week(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final week = progress.week;
    final today = progress.now.toLocal().weekday - 1;
    final (:lessons, :xp) = weekResult(course, progress);
    final note = lessons == 0
        ? 'Penuhi target, kotaknya terisi.'
        : '$lessons pelajaran · $xp XP';
    return TapCard(
      label: 'Minggu ini: ${weekWords(week, today)}. $note Lihat kalender',
      padding: const EdgeInsets.all(16),
      onTap: () => _openCalendar(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Minggu ini', style: text.titleMedium),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: WeekTiles(week: week, today: today),
          ),
          const SizedBox(height: 8),
          Text(note, style: text.bodySmall),
        ],
      ),
    );
  }

  /// A number, so that every tap scrolls there again.
  void _openCalendar(BuildContext context) =>
      context.go('/profile', extra: DateTime.now().microsecondsSinceEpoch);

  Widget _link(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap, {
    String? label,
  }) => Expanded(
    child: TapCard(
      label: label ?? title,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          Icon(icon),
          // One word, which large text would break in two.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: Theme.of(context).extension<Palette>()!.ink),
            ),
          ),
        ],
      ),
    ),
  );
}
