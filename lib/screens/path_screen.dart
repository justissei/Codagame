import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/class_list.dart';
import '../widgets/roadmap_picker.dart';

/// Jalur: the classes of a roadmap in order.
class PathScreen extends StatelessWidget {
  const PathScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    // shortcut: always the first roadmap, remember a choice once two can open
    final roadmap = course.roadmaps.first;
    return Scaffold(
      body: SafeArea(
        // Not a Center: a short list would hang halfway down the screen.
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // Not a ListView: that drops the opened boxes once they are far off.
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Peta jalur',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 16),
                  RoadmapPicker(roadmaps: course.roadmaps, selected: roadmap),
                  const SizedBox(height: 24),
                  ClassList(
                    course: course,
                    chapters: roadmap.chapters,
                    progress: progress,
                    account: account,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
