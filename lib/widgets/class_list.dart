import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/sync.dart';
import '../screens/home_logic.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'reward_box.dart';
import 'tap_row.dart';
import 'tile_floor.dart';
import 'unfold.dart';

/// One box per class, unfolding into its lessons to jump ahead or repeat.
class ClassList extends StatefulWidget {
  const ClassList({
    super.key,
    required this.course,
    required this.chapters,
    required this.progress,
    required this.account,
    this.catalog = false,
  });

  final Course course;

  /// The classes of [course] to show.
  final List<Chapter> chapters;
  final ProgressStore progress;
  final AccountSync account;

  /// To pick from, not to follow: all start closed, and a class not started
  /// tells how many lessons it has.
  final bool catalog;

  @override
  State<ClassList> createState() => _ClassListState();
}

class _ClassListState extends State<ClassList> {
  /// The finished lesson whose actions are showing.
  String? _openId;

  /// Classes the learner opened or closed; the rest follow the current one.
  final _chapterOpen = <String, bool>{};

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.progress, widget.account]),
    builder: (context, _) {
      final done = widget.progress.done;
      final next = nextLesson(widget.course, done);
      final current = widget.catalog
          ? null
          : currentChapter(widget.course, done);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final chapter in widget.chapters)
            KeyedSubtree(
              key: ValueKey(chapter.id),
              child: _chapter(
                context,
                chapter,
                done,
                next: next,
                open: _chapterOpen[chapter.id] ?? chapter == current,
              ),
            ),
        ],
      );
    },
  );

  Widget _chapter(
    BuildContext context,
    Chapter chapter,
    Set<String> done, {
    required Lesson? next,
    required bool open,
  }) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final started = chapter.lessons.any((l) => done.contains(l.id));
    final status = widget.catalog && !started && chapter.lessons.isNotEmpty
        ? '${chapter.lessons.length} pelajaran'
        : chapterStatus(chapter, done);
    final box = boxStateOf(chapter, widget.progress);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: Unfold(
        open: open,
        header: TapRow(
          label: '${chapter.title}, $status',
          isHeader: true,
          expanded: open,
          onTap: () => setState(() => _chapterOpen[chapter.id] = !open),
          child: Row(
            children: [
              if (box == BoxState.opened) ...[
                CustomPaint(
                  size: const Size.square(32),
                  painter: StickerPainter(Reward.of(chapter.id)!, p),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Padding(
                  // With the row's own 8 this is the 16 of a Panel.
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Ends(
                    Text(chapter.title, style: text.titleMedium),
                    Text(
                      status,
                      style: text.bodySmall!.merge(
                        status == _finished ? _finishedStyle(p) : null,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: unfoldDuration(context),
                child: Icon(Icons.expand_more, color: p.inkMuted),
              ),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(chapter.description, style: text.bodySmall),
            ),
            for (final lesson in chapter.lessons)
              _lesson(context, lesson, done, isNext: lesson == next),
            _LessonRow(
              title: 'Mini proyek: ${chapter.miniProject}',
              note: const ['Segera hadir'],
              tile: TileState.empty,
            ),
            if (box != null)
              _LessonRow(
                title: 'Kotak hadiah',
                note: [
                  switch (box) {
                    BoxState.locked =>
                      'Terbuka setelah semua pelajaran selesai',
                    BoxState.ready => 'Siap dibuka',
                    BoxState.opened => 'Sudah dibuka',
                  },
                ],
                tile: switch (box) {
                  BoxState.locked => TileState.empty,
                  BoxState.ready => TileState.next,
                  BoxState.opened => TileState.finished,
                },
                onTap: () => context.push('/reward/${chapter.id}'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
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
    return _LessonRow(
      title: lesson.title,
      note: [
        if (finished) _finished,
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
        FilledButton(
          onPressed: start,
          style: _smallButton,
          child: const Text('Pelajari ulang'),
        ),
      ],
    );
  }
}

const _finished = 'Selesai';

/// The green alone is close to the muted grey beside it, so it is bolder too.
TextStyle _finishedStyle(Palette p) =>
    TextStyle(color: p.success, fontWeight: FontWeight.w600);

/// Quieter than the lesson title above it; still 48 to the touch.
final _smallButton = FilledButton.styleFrom(
  minimumSize: const Size(48, 36),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  tapTargetSize: MaterialTapTargetSize.padded,
  textStyle: const TextStyle(
    fontFamily: 'Lexend',
    fontSize: 13,
    fontWeight: FontWeight.w500,
  ),
);

class _LessonRow extends StatelessWidget {
  const _LessonRow({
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
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Unfold(
      open: expanded ?? false,
      header: TapRow(
        label: [
          title,
          ...note,
          if (tile == TileState.next) 'berikutnya',
        ].join(', '),
        expanded: expanded,
        onTap: onTap,
        child: Row(
          children: [
            CustomPaint(
              size: const Size.square(32),
              painter: TilePainter(tile, p),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: onTap != null
                        ? text.bodyMedium
                        : text.bodyMedium!.copyWith(color: p.inkMuted),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        for (final (i, part) in note.indexed) ...[
                          if (i > 0) const TextSpan(text: ' · '),
                          TextSpan(
                            text: part,
                            style: part == _finished ? _finishedStyle(p) : null,
                          ),
                        ],
                      ],
                    ),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      child: Padding(
        // Lines up with the title, past the tile.
        padding: const EdgeInsets.fromLTRB(60, 0, 16, 8),
        child: Wrap(spacing: 8, children: actions),
      ),
    );
  }
}
