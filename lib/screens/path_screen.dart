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
                  _Row(
                    title: lesson.title,
                    note: needsLogin(course, lesson.id, account)
                        ? 'Perlu masuk'
                        : '${lesson.minutes} menit',
                    tile: done.contains(lesson.id)
                        ? TileState.finished
                        : lesson == next
                        ? TileState.next
                        : TileState.empty,
                    onTap: () => context.push('/lesson/${lesson.id}'),
                  ),
                _Row(
                  title: 'Mini proyek: ${chapter.miniProject}',
                  note: 'Segera hadir',
                  tile: TileState.empty,
                ),
              ],
            ),
          ),
        ],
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
  });

  final String title;
  final String note;
  final TileState tile;

  /// Null for something that cannot be opened yet.
  final VoidCallback? onTap;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final open = widget.onTap != null;
    final state = switch (widget.tile) {
      TileState.finished => ', selesai',
      TileState.next => ', berikutnya',
      TileState.empty => '',
    };
    return Semantics(
      container: true,
      label: '${widget.title}, ${widget.note}$state',
      button: open,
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
                child: _Ends(
                  Text(
                    widget.title,
                    style: open
                        ? text.bodyMedium
                        : text.bodyMedium!.copyWith(color: p.inkMuted),
                  ),
                  Text(widget.note, style: text.bodySmall),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
