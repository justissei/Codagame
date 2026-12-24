import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/streak.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/reward_box.dart';

/// Hadiah: the streak stickers and every chapter's reward box.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({
    super.key,
    required this.course,
    required this.progress,
  });

  final Course course;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: progress,
            builder: (context, _) => _content(context),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final (:days, :freezes) = progress.streak;
    final best = progress.bestStreak;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Semantics(
          header: true,
          child: Text('Hadiah', style: text.headlineSmall),
        ),
        const SizedBox(height: 24),
        _Group(
          title: 'Streak',
          note: days > 0
              ? '$days hari berturut-turut'
              : 'Belum ada streak. Penuhi target harianmu untuk memulai.',
          rows: [
            for (final s in StreakSticker.values)
              _Row(
                title: s.stickerName,
                note: best >= s.days
                    ? 'Sudah didapat'
                    : '${s.days - days} hari lagi',
                sticker: best >= s.days ? StreakStickerPainter(s, p) : null,
              ),
          ],
          footer: 'Pelindung streak: $freezes dari $maxFreezes',
        ),
        const SizedBox(height: 12),
        _Group(
          title: 'Kotak bab',
          note: 'Tiap kotak berisi satu tema editor dan satu stiker.',
          rows: [for (final c in course.chapters) _box(context, c, p)],
        ),
      ],
    );
  }

  Widget _box(BuildContext context, Chapter chapter, Palette p) {
    final state = boxStateOf(chapter, progress);
    final done = chapter.lessons.where((l) => progress.isDone(l.id)).length;
    return _Row(
      title: chapter.title,
      note: switch (state) {
        null => 'Segera hadir',
        BoxState.locked => '$done dari ${chapter.lessons.length} selesai',
        BoxState.ready => 'Siap dibuka',
        BoxState.opened => 'Sudah dibuka',
      },
      sticker: state == BoxState.opened
          ? StickerPainter(Reward.of(chapter.id)!, p)
          : null,
      highlight: state == BoxState.ready,
      onTap: state == null ? null : () => context.push('/reward/${chapter.id}'),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.note,
    required this.rows,
    this.footer,
  });

  final String title;
  final String note;
  final List<Widget> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Theme.of(context).extension<Palette>()!.surface,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: Text(title, style: text.titleMedium),
                ),
                const SizedBox(height: 4),
                Semantics(
                  container: true,
                  child: Text(note, style: text.bodySmall),
                ),
              ],
            ),
          ),
          ...rows,
          if (footer case final footer?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Semantics(
                container: true,
                child: Text(footer, style: text.bodySmall),
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.note,
    required this.sticker,
    this.highlight = false,
    this.onTap,
  });

  final String title;
  final String note;

  /// Null shows an empty tile.
  final CustomPainter? sticker;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: sticker != null
          ? CustomPaint(size: const Size.square(40), painter: sticker)
          : Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.tileEmpty,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: highlight ? p.action : p.inkMuted,
                  width: highlight ? 2 : 1,
                ),
              ),
            ),
      title: Text(title, style: text.bodyMedium),
      subtitle: Text(note, style: text.bodySmall),
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right, color: p.inkMuted),
      onTap: onTap,
    );
  }
}
