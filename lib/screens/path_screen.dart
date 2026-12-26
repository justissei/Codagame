import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../widgets/class_card.dart';
import '../widgets/ends.dart';
import '../widgets/road_stop.dart';
import '../widgets/roadmap_picker.dart';
import 'home_logic.dart';

/// Jalur: the classes of the chosen roadmap in numbered parts, or the cards to
/// choose one from.
class PathScreen extends StatefulWidget {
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
  State<PathScreen> createState() => _PathScreenState();
}

class _PathScreenState extends State<PathScreen> {
  /// Looking at the other roadmaps, with one chosen already.
  bool _changing = false;

  void _pick(Roadmap roadmap) {
    widget.progress.setRoadmap(roadmap.title);
    setState(() => _changing = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      // Not a Center: a short list would hang halfway down the screen.
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: widget.progress,
            builder: (context, _) => _content(context),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chosen = chosenRoadmap(widget.course, widget.progress);
    final picking = chosen == null || _changing;
    return SingleChildScrollView(
      // Choosing and following each start at the top.
      key: ValueKey(picking),
      // The button beside the title is 18 taller than the title, which would
      // stand lower than on the other tabs.
      padding: EdgeInsets.fromLTRB(20, chosen == null ? 20 : 11, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Ends(
            Semantics(
              header: true,
              child: Text(
                picking ? 'Pilih roadmap' : chosen.title,
                style: text.headlineSmall,
              ),
            ),
            chosen == null
                ? const SizedBox()
                : TextButton(
                    onPressed: () => setState(() => _changing = !_changing),
                    child: Text(_changing ? 'Batal' : 'Ganti roadmap'),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            picking
                ? 'Roadmap menentukan urutan belajarmu. Progresmu tetap ada '
                      'kalau nanti kamu ganti.'
                : chosen.description,
            style: text.bodySmall,
          ),
          if (picking) ...[
            const SizedBox(height: 16),
            // Out of the button "Ganti roadmap", right above it.
            GrowIn(
              from: Alignment.topRight,
              child: RoadmapPicker(
                roadmaps: widget.course.roadmaps,
                selected: chosen,
                onPick: _pick,
              ),
            ),
          ] else
            for (final (i, section) in chosen.sections.indexed) ...[
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  '${i + 1}. ${section.title}',
                  style: text.titleMedium,
                ),
              ),
              const SizedBox(height: 12),
              ..._road(context, section),
              if (section.chapters.isEmpty && section.soon.isEmpty) ...[
                Text('Segera hadir', style: text.bodySmall),
              ],
            ],
        ],
      ),
    );
  }

  /// The classes of one part along a line that shows how far the learner is.
  List<Widget> _road(
    BuildContext context,
    ({String title, List<Chapter> chapters, List<SoonClass> soon}) section,
  ) {
    final progress = widget.progress;
    final done = progress.done;
    // An exam passed fills the line like the lessons would.
    double way(Chapter c) =>
        progress.skipped.contains(c.id) ? 1 : progressOf(c, done);
    final current = currentChapter(widget.course, widget.progress);
    ClassCard card(String id, IconData icon, String title, Chapter? c) =>
        ClassCard(
          icon: icon,
          title: title,
          status: c == null
              ? 'Segera hadir'
              : way(c) == 1 && progressOf(c, done) < 1
              ? 'Lulus ujian'
              : classStatus(c, done),
          soon: c == null,
          locked: c != null && classLock(widget.course, progress, c) != null,
          wide: true,
          progress: c == null ? 0 : progressOf(c, done),
          tag: classTag(id, from: 'path'),
          onTap: () => openClass(context, id, from: 'path'),
        );
    final stops = [
      for (final c in section.chapters)
        (
          way(c) == 1
              ? StopState.finished
              : c == current
              ? StopState.current
              : StopState.ahead,
          way(c),
          card(c.id, c.icon, c.title, c),
        ),
      for (final c in section.soon)
        (StopState.ahead, 0.0, card(c.title, c.icon, c.title, null)),
    ];
    return [
      for (final (i, (state, progress, card)) in stops.indexed)
        Rise(
          i,
          key: ValueKey(card.title),
          child: RoadStop(
            state: state,
            progress: progress,
            isLast: i == stops.length - 1,
            child: card,
          ),
        ),
    ];
  }
}
