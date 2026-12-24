import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';
import '../widgets/tile_floor.dart';
import 'home_logic.dart';

/// Beranda: one thing to do (continue the next lesson), then the
/// current chapter's tile floor and the other chapters.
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
    final currentDone = current.lessons.where((l) => done.contains(l.id));
    final xp = totalXp(course, progress);
    final streak = progress.streak.days;
    final goal = Text(goalStatus(progress), style: text.bodySmall);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Ends(
          Text(
            progress.name.isEmpty ? 'Kodelima' : 'Halo, ${progress.name}',
            style: text.headlineSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text.rich(
            TextSpan(
              children: [
                if (streak > 0) ...[
                  ..._stat(streak, 'hari', p),
                  TextSpan(
                    text: ' · ',
                    style: TextStyle(color: p.inkMuted),
                  ),
                ],
                ..._stat(xp, 'XP', p),
              ],
            ),
            semanticsLabel: streak > 0 ? 'Streak $streak hari, $xp XP' : null,
            style: text.bodyMedium,
          ),
        ),
        const SizedBox(height: 24),
        Panel(
          child: next == null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Semua pelajaran yang ada sudah selesai',
                        style: text.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pelajaran baru segera hadir. Mengulang pelajaran juga '
                      'dihitung untuk target harianmu.',
                      style: text.bodySmall,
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
                      child: Text(next.title, style: text.titleMedium),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${current.title} · Pelajaran '
                      '${current.lessons.indexOf(next) + 1} · '
                      '${next.minutes} menit',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    goal,
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push('/lesson/${next.id}'),
                      child: Text(
                        needsLogin(course, next.id, account)
                            ? 'Masuk untuk lanjut'
                            : 'Lanjutkan pelajaran',
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Ends(
                Text(current.title, style: text.titleMedium),
                Text(
                  '${currentDone.length} dari ${current.lessons.length} selesai',
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              // Keeps the floor from outweighing the continue button on wide
              // screens.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: TileFloor(
                  label: current.title,
                  done: currentDone.length,
                  total: current.lessons.length,
                ),
              ),
            ],
          ),
        ),
        for (final chapter in course.chapters)
          if (chapter != current) ...[
            const SizedBox(height: 12),
            Panel(
              child: Ends(
                Text(chapter.title, style: text.titleMedium),
                Text(chapterStatus(chapter, done), style: text.bodySmall),
              ),
            ),
          ],
      ],
    );
  }

  List<TextSpan> _stat(int number, String unit, Palette p) => [
    TextSpan(
      text: '$number ',
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    TextSpan(
      text: unit,
      style: TextStyle(color: p.inkMuted),
    ),
  ];
}
