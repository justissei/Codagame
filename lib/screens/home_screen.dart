import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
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
    final next = course.lessons.where((l) => !done.contains(l.id)).firstOrNull;
    final current = next != null
        ? course.chapterOf(next)
        : course.chapters.lastWhere((c) => c.lessons.isNotEmpty);
    final currentDone = current.lessons.where((l) => done.contains(l.id));
    final xp = totalXp(course, done);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Row(
          children: [
            Expanded(child: Text('Codagame', style: text.titleMedium)),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$xp ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: 'XP',
                    style: TextStyle(color: p.inkMuted),
                  ),
                ],
              ),
              semanticsLabel: '$xp XP',
              style: text.bodyMedium,
            ),
          ],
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
                        style: text.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Pelajaran baru segera hadir.', style: text.bodySmall),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(next.title, style: text.headlineSmall),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${current.title} · Pelajaran '
                      '${current.lessons.indexOf(next) + 1} · '
                      '${next.minutes} menit',
                      style: text.bodySmall,
                    ),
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
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                current.title,
                style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              '${currentDone.length} dari ${current.lessons.length} selesai',
              style: text.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Keeps the floor from outweighing the continue button on wide screens.
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TileFloor(
              label: current.title,
              done: currentDone.length,
              total: current.lessons.length,
            ),
          ),
        ),
        const SizedBox(height: 20),
        for (final chapter in course.chapters)
          if (chapter != current) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(child: Text(chapter.title, style: text.bodyMedium)),
                  Text(chapterStatus(chapter, done), style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
