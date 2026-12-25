import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/stickers.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/class_card.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/tap_row.dart';
import '../widgets/week_tiles.dart';
import 'home_logic.dart';

/// Beranda: one thing to do (continue the next lesson), then this week, what
/// was studied last and the new classes.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
  });

  final Course course;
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
            builder: (context, _) => _content(context, progress.done),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context, Set<String> done) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final next = nextLesson(course, done);
    final current = currentChapter(course, done);
    final recent = recentPlaces(course, progress);
    final added = course.added.where(
      (c) => !recent.contains(c) && !c.lessons.any((l) => done.contains(l.id)),
    );
    final xp = totalXp(course, progress);
    final level = levelOf(xp);
    final photo = photoOf(course, progress);
    final freezes = progress.streak.freezes;
    final week = progress.week;
    final boost = nextBoost(progress);
    // Smaller than elsewhere, so that the roadmap bar above leads.
    final title = text.titleMedium!.copyWith(fontSize: 16);
    final small = text.bodySmall!.copyWith(fontSize: 12);
    final goal = Text(goalStatus(progress), style: small);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: Rise.all([
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  progress.name.isEmpty ? 'Kodelima' : 'Halo, ${progress.name}',
                  style: text.headlineSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            _PhotoButton(photo),
          ],
        ),
        const SizedBox(height: 24),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RoadmapProgress(
                roadmap: roadmapOf(course, progress),
                progress: progress,
              ),
              const SizedBox(height: 16),
              next == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Semua pelajaran yang ada sudah selesai',
                            style: title,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pelajaran baru segera hadir. Mengulang pelajaran juga '
                          'dihitung untuk target harianmu.',
                          style: small,
                        ),
                        const SizedBox(height: 4),
                        goal,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(next.title, style: title),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${current.title} · Pelajaran '
                          '${current.lessons.indexOf(next) + 1} · '
                          '${next.minutes} menit',
                          style: small,
                        ),
                        const SizedBox(height: 4),
                        goal,
                        const SizedBox(height: 8),
                        FilledButton(
                          style: smallButton,
                          onPressed: () => context.push(lessonUrl(next.id)),
                          child: Text(
                            needsLogin(course, next.id, account)
                                ? 'Masuk untuk lanjut'
                                : 'Lanjutkan pelajaran',
                          ),
                        ),
                      ],
                    ),
            ],
          ),
        ),
        if (boost != null) ...[
          const SizedBox(height: 12),
          TapCard(
            label: '$boost. Buka Hadiah',
            onTap: () => context.go('/rewards'),
            child: Row(
              children: [
                Expanded(child: Text(boost, style: text.bodyMedium)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: p.inkMuted),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Minggu ini', style: text.titleMedium),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: WeekTiles(
                  week: week,
                  today: progress.now.toLocal().weekday - 1,
                ),
              ),
              if (week.every((mark) => mark == null)) ...[
                const SizedBox(height: 12),
                Text(
                  'Penuhi target hari ini supaya kotaknya terisi.',
                  style: text.bodySmall,
                ),
              ],
              if (week.contains(DayMark.saved)) ...[
                const SizedBox(height: 12),
                Text(
                  'Hari bertanda perisai ditutup pelindung streak.',
                  style: text.bodySmall,
                ),
              ],
              if (xp > 0 || freezes > 0) ...[
                const SizedBox(height: 12),
                Text(
                  'Level $level, ${Tier.of(level).title} · $xp XP',
                  style: text.bodyMedium,
                ),
                if (freezes > 0)
                  Text('$freezes pelindung streak', style: text.bodyMedium),
              ],
            ],
          ),
        ),
        if (recent.isNotEmpty)
          ..._cards(context, 'Terakhir dipelajari', [
            for (final place in recent)
              switch (place) {
                final Roadmap r => ClassCard(
                  icon: Icons.route_outlined,
                  title: r.title,
                  status: _lessonCount(r, progress),
                  onTap: () => context.go('/path'),
                ),
                final Chapter c => _classCard(context, c),
                _ => const SizedBox(),
              },
          ]),
        if (added.isNotEmpty)
          ..._cards(context, 'Kelas baru', [
            for (final c in added) _classCard(context, c),
          ]),
      ]),
    );
  }

  List<Widget> _cards(BuildContext context, String title, List<Widget> cards) =>
      [
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 12),
        CardGrid(cards: cards),
      ];

  Widget _classCard(BuildContext context, Chapter c) => ClassCard(
    icon: c.icon,
    title: c.title,
    status: classStatus(c, progress.done),
    onTap: () => context.push('/class/${c.id}'),
  );
}

/// The learner's photo, or a person while none is chosen. Leads to Akun.
class _PhotoButton extends StatelessWidget {
  const _PhotoButton(this.photo);

  final Sticker? photo;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return PressScale(
      builder: (context, onPress) => Semantics(
        button: true,
        label: 'Akun',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/settings/account'),
          onHighlightChanged: onPress,
          child: ExcludeSemantics(
            child: photo == null
                ? CircleAvatar(
                    radius: 24,
                    backgroundColor: p.surface,
                    child: Icon(Icons.person_outline, color: p.inkMuted),
                  )
                : ProfilePhoto(photo!),
          ),
        ),
      ),
    );
  }
}

String _lessonCount(Roadmap roadmap, ProgressStore progress) {
  final lessons = [for (final c in roadmap.chapters) ...c.lessons];
  final done = lessons.where((l) => progress.isDone(l.id)).length;
  return '$done dari ${lessons.length} pelajaran';
}

/// How far along the roadmap the learner is, with the state of the streak.
class _RoadmapProgress extends StatelessWidget {
  const _RoadmapProgress({required this.roadmap, required this.progress});

  final Roadmap roadmap;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final lessons = [for (final c in roadmap.chapters) ...c.lessons];
    final done = lessons.where((l) => progress.isDone(l.id)).length;
    final days = progress.streak.days;
    final (icon, color, streak) = switch (progress.streakMark) {
      DayMark.reached => (
        Icons.local_fire_department,
        p.flame,
        'Streak $days hari',
      ),
      DayMark.saved => (
        Icons.ac_unit,
        p.ice,
        'Streak $days hari, dijaga pelindung',
      ),
      null => (Icons.local_fire_department, p.inkMuted, 'Belum ada streak'),
    };
    return MergeSemantics(
      child: Row(
        children: [
          Icon(icon, size: 44, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Ends(
                  Text(roadmap.title, style: text.titleMedium),
                  Text(_lessonCount(roadmap, progress), style: text.bodySmall),
                ),
                const SizedBox(height: 8),
                // The line above says the same in words.
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: done / lessons.length,
                    minHeight: 16,
                    borderRadius: BorderRadius.circular(4),
                    color: p.tileSage,
                    backgroundColor: p.tileEmpty,
                  ),
                ),
                const SizedBox(height: 8),
                Text(streak, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
