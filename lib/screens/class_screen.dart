import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/class_list.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';
import '../widgets/settings_page.dart';
import '../widgets/tile_floor.dart';
import 'home_logic.dart';

/// One class, opened from Kelas or Beranda: its progress and its lessons.
class ClassScreen extends StatelessWidget {
  const ClassScreen({
    super.key,
    required this.course,
    required this.chapter,
    required this.progress,
    required this.account,
  });

  final Course course;
  final Chapter chapter;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SettingsPage(
      title: chapter.title,
      fallback: '/classes',
      children: [
        if (chapter.lessons.isNotEmpty)
          Panel(
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Ends(
                    Text('Kemajuan', style: text.titleMedium),
                    Text(
                      chapterStatus(chapter, progress.done),
                      style: text.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: TileFloor(
                      label: chapter.title,
                      done: chapter.lessons
                          .where((l) => progress.isDone(l.id))
                          .length,
                      total: chapter.lessons.length,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ClassList(
          course: course,
          chapters: [chapter],
          progress: progress,
          account: account,
          single: true,
        ),
      ],
    );
  }
}
