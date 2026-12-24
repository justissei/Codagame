import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/tile_floor.dart';
import 'home_logic.dart';

/// Jalur: every chapter with its lessons, open to jump ahead or repeat.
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
  /// The finished lesson whose actions are showing.
  String? _openId;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.progress, widget.account]),
            builder: (context, _) => _content(context, widget.progress.done),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context, Set<String> done) {
    final course = widget.course;
    final text = Theme.of(context).textTheme;
    final next = course.lessons.where((l) => !done.contains(l.id)).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Semantics(
          header: true,
          child: Text('Peta jalur', style: text.headlineSmall),
        ),
        for (final chapter in course.chapters) ...[
          const SizedBox(height: 24),
          _Ends(
            Semantics(
              header: true,
              child: Text(chapter.title, style: text.titleMedium),
            ),
            Text(chapterStatus(chapter, done), style: text.bodySmall),
          ),
          const SizedBox(height: 4),
          Text(chapter.description, style: text.bodySmall),
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context).extension<Palette>()!.surface,
            borderRadius: BorderRadius.circular(6),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final lesson in chapter.lessons)
                  _lesson(context, lesson, done, isNext: lesson == next),
                _Row(
                  title: 'Mini proyek: ${chapter.miniProject}',
                  note: const ['Segera hadir'],
                  tile: TileState.empty,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _lesson(
    BuildContext context,
    Lesson lesson,
    Set<String> done, {
    required bool isNext,
  }) {
    final finished = done.contains(lesson.id);
    void start() => context.push('/lesson/${lesson.id}');
    return _Row(
      title: lesson.title,
      note: [
        if (finished) 'Selesai',
        if (needsLogin(widget.course, lesson.id, widget.account))
          'Perlu masuk'
        else
          '${lesson.minutes} menit',
      ],
      tile: finished
          ? TileState.finished
          : isNext
          ? TileState.next
          : TileState.empty,
      expanded: finished ? _openId == lesson.id : null,
      onTap: finished
          ? () => setState(
              () => _openId = _openId == lesson.id ? null : lesson.id,
            )
          : start,
      actions: [
        FilledButton(onPressed: start, child: const Text('Pelajari ulang')),
      ],
    );
  }
}

/// [start] and [end] at both ends of a line; [end] drops below when large
/// text leaves no room.
class _Ends extends StatelessWidget {
  const _Ends(this.start, this.end);

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [start, end],
    ),
  );
}

class _Row extends StatefulWidget {
  const _Row({
    required this.title,
    required this.note,
    required this.tile,
    this.onTap,
    this.expanded,
    this.actions = const [],
  });

  final String title;
  final List<String> note;
  final TileState tile;

  /// Null for something that cannot be opened yet.
  final VoidCallback? onTap;

  /// Whether [actions] show; null when a tap opens the lesson itself.
  final bool? expanded;
  final List<Widget> actions;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _focused = false;

  @override
  void didUpdateWidget(_Row old) {
    super.didUpdateWidget(old);
    if (widget.expanded == true && old.expanded != true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// The actions of a row at the bottom would open out of sight.
  void _reveal() {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final enabled = widget.onTap != null;
    final row = Semantics(
      container: true,
      label: [
        widget.title,
        ...widget.note,
        if (widget.tile == TileState.next) 'berikutnya',
      ].join(', '),
      button: enabled,
      expanded: widget.expanded,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          foregroundDecoration: _focused
              ? BoxDecoration(
                  border: Border.all(color: p.action, width: 2),
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: Row(
            children: [
              CustomPaint(
                size: const Size.square(32),
                painter: TilePainter(widget.tile, p),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: enabled
                          ? text.bodyMedium
                          : text.bodyMedium!.copyWith(color: p.inkMuted),
                    ),
                    Text(widget.note.join(' · '), style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (widget.expanded ?? false)
          Padding(
            // Lines up with the title, past the tile.
            padding: const EdgeInsets.fromLTRB(60, 4, 16, 12),
            child: Wrap(spacing: 8, runSpacing: 8, children: widget.actions),
          ),
      ],
    );
  }
}
