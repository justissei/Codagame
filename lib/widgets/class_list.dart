import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/sync.dart';
import '../screens/home_logic.dart';
import '../store/progress_store.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'tap_row.dart';
import 'tile_floor.dart';
import 'unfold.dart';

/// A class's own icon, left of its title.
class ClassIcon extends StatelessWidget {
  const ClassIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: 32, color: Theme.of(context).extension<Palette>()!.ink);
}

/// One box per class, unfolding into a card per lesson to jump ahead or
/// repeat.
class ClassList extends StatefulWidget {
  const ClassList({
    super.key,
    required this.course,
    required this.chapters,
    required this.progress,
    required this.account,
    this.single = false,
  });

  final Course course;

  /// The classes of [course] to show.
  final List<Chapter> chapters;
  final ProgressStore progress;
  final AccountSync account;

  /// On the page of one class: just its lessons, whatever the roadmap says is
  /// next.
  final bool single;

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
      if (widget.single) {
        final chapter = widget.chapters.single;
        final next = chapter.lessons.where((l) => !done.contains(l.id));
        return _lessons(context, chapter, done, next: next.firstOrNull);
      }
      final current = currentChapter(widget.course, done);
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
    final status = chapterStatus(chapter, done);
    return Unfold(
      open: open,
      header: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: TapRow(
          label: '${chapter.title}, $status',
          isHeader: true,
          expanded: open,
          onTap: () => setState(() => _chapterOpen[chapter.id] = !open),
          child: Row(
            children: [
              ClassIcon(chapter.icon),
              const SizedBox(width: 12),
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
                duration: motion(context),
                child: Icon(Icons.expand_more, color: p.inkMuted),
              ),
            ],
          ),
        ),
      ),
      // Set in from the class box, so its cards read as part of it.
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 8),
        child: _lessons(context, chapter, done, next: next),
      ),
    );
  }

  Widget _lessons(
    BuildContext context,
    Chapter chapter,
    Set<String> done, {
    required Lesson? next,
  }) {
    final text = Theme.of(context).textTheme;
    final box = boxStateOf(chapter, widget.progress);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(chapter.description, style: text.bodySmall),
        for (final lesson in chapter.lessons)
          _lesson(context, lesson, done, isNext: lesson == next),
        if (!chapter.lessons.any((l) => l.isProject))
          _LessonCard(
            icon: Icons.handyman_outlined,
            title: 'Mini proyek: ${chapter.miniProject}',
            note: const ['Segera hadir'],
            state: TileState.empty,
          ),
        if (box != null)
          _LessonCard(
            icon: Icons.card_giftcard,
            title: 'Kotak hadiah',
            note: [
              switch (box) {
                BoxState.locked => 'Terbuka setelah semua pelajaran selesai',
                BoxState.ready => 'Siap dibuka',
                BoxState.opened => 'Sudah dibuka',
              },
            ],
            state: switch (box) {
              BoxState.locked => TileState.empty,
              BoxState.ready => TileState.next,
              BoxState.opened => TileState.finished,
            },
            onTap: () => context.push('/reward/${chapter.id}'),
          ),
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
    void start() => context.push(lessonUrl(lesson.id, byClass: widget.single));
    return _LessonCard(
      icon: lesson.icon,
      title: lesson.title,
      note: [
        if (finished) _finished,
        if (needsLogin(widget.course, lesson.id, widget.account))
          'Perlu masuk'
        else
          '${lesson.minutes} menit',
      ],
      state: finished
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
          style: smallButton,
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

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.icon,
    required this.title,
    required this.note,
    required this.state,
    this.onTap,
    this.expanded,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final List<String> note;
  final TileState state;

  /// Null for something that cannot be opened yet.
  final VoidCallback? onTap;

  /// Whether [actions] show; null when a tap opens the lesson itself.
  final bool? expanded;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: state == TileState.next
            ? BorderSide(color: p.terracotta, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Unfold(
        open: expanded ?? false,
        header: TapRow(
          label: [
            title,
            ...note,
            if (state == TileState.next) 'berikutnya',
          ].join(', '),
          expanded: expanded,
          onTap: onTap,
          child: Row(
            children: [
              Icon(
                icon,
                color: switch (state) {
                  TileState.finished => p.success,
                  TileState.next => p.terracotta,
                  TileState.empty => p.inkMuted,
                },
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
                              style: part == _finished
                                  ? _finishedStyle(p)
                                  : null,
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
          // Lines up with the title, past the icon.
          padding: const EdgeInsets.fromLTRB(52, 0, 16, 8),
          child: Wrap(spacing: 8, children: actions),
        ),
      ),
    );
  }
}
