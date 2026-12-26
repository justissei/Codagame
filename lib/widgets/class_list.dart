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
import 'confirm.dart';
import 'tap_row.dart';
import 'tile_floor.dart';
import 'unfold.dart';

/// A card per lesson of one class, to start, jump ahead or repeat.
class ClassList extends StatefulWidget {
  const ClassList({
    super.key,
    required this.course,
    required this.chapter,
    required this.progress,
    required this.account,
    required this.byClass,
  });

  final Course course;
  final Chapter chapter;
  final ProgressStore progress;
  final AccountSync account;

  /// Opened by itself, not from the roadmap.
  final bool byClass;

  @override
  State<ClassList> createState() => _ClassListState();
}

class _ClassListState extends State<ClassList> {
  /// The finished lesson whose actions are showing.
  String? _openId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.progress, widget.account]),
    builder: (context, _) => _lessons(context),
  );

  Widget _lessons(BuildContext context) {
    final chapter = widget.chapter;
    final done = widget.progress.done;
    final next = chapter.lessons.where((l) => !done.contains(l.id)).firstOrNull;
    final box = boxStateOf(chapter, widget.progress);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: Rise.all([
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
      ]),
    );
  }

  /// Says what a locked lesson waits for, and offers to go there.
  Future<void> _askFirst(Lesson lock) async {
    final other = widget.course.chapterOf(lock);
    final sameClass = other == widget.chapter;
    final go = await confirm(
      context,
      title: 'Masih terkunci',
      message: sameClass
          ? 'Selesaikan "${lock.title}" dulu.'
          : classLockText(other),
      no: 'Tutup',
      yes: sameClass ? 'Buka pelajarannya' : 'Buka kelasnya',
    );
    if (!mounted || !go) return;
    if (sameClass) {
      context.push(lessonUrl(lock.id, byClass: widget.byClass));
    } else {
      openClass(context, other.id, from: 'path');
    }
  }

  Widget _lesson(
    BuildContext context,
    Lesson lesson,
    Set<String> done, {
    required bool isNext,
  }) {
    final finished = done.contains(lesson.id);
    final lock = lessonLock(
      widget.course,
      widget.progress,
      lesson,
      byClass: widget.byClass,
    );
    void start() => context.push(lessonUrl(lesson.id, byClass: widget.byClass));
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
          : isNext && lock == null
          ? TileState.next
          : TileState.empty,
      locked: lock != null,
      expanded: finished ? _openId == lesson.id : null,
      onTap: finished
          ? () => setState(
              () => _openId = _openId == lesson.id ? null : lesson.id,
            )
          : lock != null
          ? () => _askFirst(lock)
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
    this.locked = false,
    this.expanded,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final List<String> note;
  final TileState state;

  /// Null for something that cannot be opened yet.
  final VoidCallback? onTap;

  /// Waits for another lesson; a tap says which.
  final bool locked;

  /// Whether [actions] show; null when a tap opens the lesson itself.
  final bool? expanded;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Pressable(
      enabled: onTap != null,
      child: Material(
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
              if (locked) 'terkunci',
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
                        style: onTap != null && !locked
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
                if (locked) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.lock_outline, size: 20, color: p.inkMuted),
                ],
              ],
            ),
          ),
          child: Padding(
            // Lines up with the title, past the icon.
            padding: const EdgeInsets.fromLTRB(52, 0, 16, 8),
            child: Wrap(spacing: 8, children: actions),
          ),
        ),
      ),
    );
  }
}
