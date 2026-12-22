import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/panel.dart';
import '../widgets/tile_floor.dart';
import 'home_demo_data.dart';

/// Beranda: one thing to do (continue the next lesson), then the
/// current chapter's tile floor and the other chapters.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.course, required this.progress});

  final Course course;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;

    Widget stat(int value, String unit) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$value ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: unit,
            style: TextStyle(color: p.inkMuted),
          ),
        ],
      ),
      style: text.bodyMedium,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Codagame', style: text.titleMedium)),
                    Semantics(
                      label: 'Streak $demoStreakDays hari, $demoXp XP',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          stat(demoStreakDays, 'hari'),
                          const SizedBox(width: 16),
                          stat(demoXp, 'XP'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(demoLessonTitle, style: text.headlineSmall),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$demoChapter · Pelajaran $demoLessonNumber · '
                        '$demoLessonMinutes menit',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          final next = course.lessons
                              .where((l) => !progress.isDone(l.id))
                              .firstOrNull;
                          if (next != null) context.push('/lesson/${next.id}');
                        },
                        child: const Text('Lanjutkan pelajaran'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        demoChapter,
                        style: text.bodyMedium!.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '$demoDone dari $demoTotal selesai',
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
                    child: const TileFloor(
                      label: demoChapter,
                      done: demoDone,
                      total: demoTotal,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                for (final chapter in demoOtherChapters) ...[
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(chapter, style: text.bodyMedium)),
                        Text('Belum mulai', style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
