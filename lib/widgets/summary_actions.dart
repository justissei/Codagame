import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../screens/home_logic.dart';
import '../store/progress_store.dart';

/// The buttons under the summary of a lesson or class, the main one first: a
/// reward box that can be opened, else home once the daily goal is met, else
/// the [next] lesson.
class SummaryActions extends StatelessWidget {
  const SummaryActions({
    super.key,
    required this.chapter,
    required this.next,
    required this.byClass,
    required this.progress,
  });

  final Chapter chapter;
  final Lesson? next;
  final bool byClass;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final goalMet = progress.goalMet;
    final home = ('Balik ke beranda', () => context.go('/'));
    (String, VoidCallback) onward(String label) => (
      label,
      () => context.pushReplacement(lessonUrl(next!.id, byClass: byClass)),
    );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final (i, (label, act)) in actions.indexed)
          if (i == 0 && (goalMet || actions.length > 1))
            FilledButton(onPressed: act, child: Text(label))
          else
            TextButton(onPressed: act, child: Text(label)),
      ],
    );
  }
}
