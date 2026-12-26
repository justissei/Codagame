import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/reminder.dart';
import '../logic/rewards.dart';
import '../logic/stickers.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/confirm.dart';
import '../widgets/catch_badge.dart';
import '../widgets/coin.dart';
import '../widgets/ends.dart';
import '../widgets/progress_bar.dart';
import '../widgets/reward_box.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/study_calendar.dart';
import '../widgets/swipe_tabs.dart';
import 'home_logic.dart';
import 'shop_section.dart';

/// Koleksi, in two parts. Hadiah: the level, the streak stickers with their
/// double XP, the calendar and every chapter's reward box. Toko: what keping buy.
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
    this.shop = false,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;

  /// Whether Toko is open.
  final bool shop;

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  Course get course => widget.course;
  ProgressStore get progress => widget.progress;
  AccountSync get account => widget.account;

  /// Without an account server there is nothing to pay with.
  bool get _shop => widget.shop && account.available;
  Timer? _boostEnd;

  @override
  void dispose() {
    _boostEnd?.cancel();
    super.dispose();
  }

  bool get _running =>
      StreakSticker.values.any((s) => s.runsUntil(progress) != null);

  Future<void> _start(StreakSticker s) async {
    final nothingNew = nextLesson(course, progress) == null;
    final sure = await confirm(
      context,
      title: 'Mulai ${s.boostName}?',
      message:
          'Waktunya langsung jalan dan tidak bisa dijeda. Pelajaran baru yang '
          'selesai sebelum waktunya habis dapat XP dua kali lipat.'
          '${nothingNew ? ' Semua pelajaran sudah kamu selesaikan, jadi '
                    'sekarang belum ada yang bisa didobelkan.' : ''}',
      no: 'Nanti saja',
      yes: 'Mulai',
    );
    if (!mounted || !sure) return;
    // It may have expired, or been started on another phone, meanwhile.
    s.lastDay(progress) != null && !_running
        ? await progress.claim(s.boostId)
        : setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: Listenable.merge([progress, account]),
            builder: (context, _) => _content(context),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = Semantics(
      header: true,
      child: Text('Koleksi', style: text.headlineSmall),
    );
    Widget part(List<Widget> children) => SingleChildScrollView(
      // Not a ListView: that forgets the calendar's month once it is far off.
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final rewards = part(_rewards(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              account.signedIn
                  ? Ends(
                      title,
                      Coins(
                        // Counts again in each part.
                        key: ValueKey(_shop),
                        progress.coins,
                        style: text.titleMedium,
                      ),
                    )
                  : title,
              if (account.available) ...[
                const SizedBox(height: 16),
                _PartSwitch(shop: _shop),
              ],
            ],
          ),
        ),
        Expanded(
          child: account.available
              ? SwipeTabs(
                  index: _shop ? 1 : 0,
                  children: [
                    rewards,
                    part([
                      ShopSection(
                        course: course,
                        progress: progress,
                        account: account,
                      ),
                    ]),
                  ],
                )
              : rewards,
        ),
      ],
    );
  }

  List<Widget> _rewards(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final (:days, :freezes) = progress.streak;
    final best = progress.bestStreak;
    _boostEnd?.cancel();
    for (final s in StreakSticker.values) {
      if (s.runsUntil(progress) case final end?) {
        _boostEnd = Timer(
          end.difference(progress.now),
          () => mounted ? setState(() {}) : null,
        );
      }
    }

    return Rise.all([
      _level(context, p),
      const SizedBox(height: 12),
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
                  ? _boostNote(s)
                  : '${s.days - days} hari lagi, ${s.boostName}',
              sticker: best >= s.days ? StreakStickerPainter(s, p) : null,
              action: s.lastDay(progress) == null
                  ? null
                  : FilledButton(
                      onPressed: _running ? null : () => _start(s),
                      child: const Text('Mulai XP dobel'),
                    ),
            ),
        ],
        footer: 'Pelindung streak: $freezes dari $maxFreezes',
      ),
      const SizedBox(height: 12),
      StudyCalendar(course: course, progress: progress),
      const SizedBox(height: 12),
      _Group(
        title: 'Kotak kelas',
        note:
            'Tiap kotak berisi satu tema editor, satu stiker, dan satu '
            'pelindung streak.',
        rows: [for (final c in course.chapters) _box(context, c, p)],
      ),
    ]);
  }

  Widget _level(BuildContext context, Palette p) {
    final xp = totalXp(course, progress);
    final level = levelOf(xp);
    final start = xpForLevel(level);
    final end = xpForLevel(level + 1);
    final tier = Tier.of(level);
    final nextTier = Tier.values.elementAtOrNull(tier.index + 1);
    final open = [
      for (final s in Sticker.values)
        if (s.isOpen(course, progress)) s,
    ];
    return _Group(
      title: 'Level $level, ${tier.title}',
      note: '$xp XP, ${end - xp} lagi ke level ${level + 1}',
      count: xp,
      counted: (n) => '$n XP, ${end - n} lagi ke level ${level + 1}',
      rows: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: ProgressBar((xp - start) / (end - start)),
        ),
        _Row(
          title: 'Stiker',
          note: '${open.length} dari ${Sticker.values.length} terbuka',
          sticker: open.isEmpty ? null : painterOf(open.last, p),
          onTap: () => context.push('/stickers'),
        ),
      ],
      footer: nextTier == null
          ? null
          : 'XP dari pelajaran menaikkan levelmu. Di level ${nextTier.level} '
                'kamu jadi ${nextTier.title} dan dapat stikernya.',
    );
  }

  String _boostNote(StreakSticker s) {
    if (s.runsUntil(progress)?.toLocal() case final end?) {
      return 'XP dobel jalan sampai ${clock(end.hour * 60 + end.minute)}';
    }
    return readyBoost(s, progress) ?? 'Sudah didapat';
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

/// Hadiah or Toko; its fill slides along with the parts.
class _PartSwitch extends StatelessWidget {
  const _PartSwitch({required this.shop});

  final bool shop;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        // SegmentedButton draws its outline this far inside its tap area.
        top: 4,
        bottom: 4,
        child: AnimatedAlign(
          alignment: shop ? Alignment.centerRight : Alignment.centerLeft,
          duration: motion(context),
          curve: settle,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).extension<Palette>()!.action,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          style: const ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(Colors.transparent),
          ),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Hadiah')),
            ButtonSegment(value: true, label: Text('Toko')),
          ],
          selected: {shop},
          onSelectionChanged: (chosen) =>
              context.go(chosen.single ? '/rewards?part=shop' : '/rewards'),
        ),
      ),
    ],
  );
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.note,
    required this.rows,
    this.footer,
    this.count,
    this.counted,
  });

  final String title;
  final String note;
  final List<Widget> rows;
  final String? footer;

  /// For a [note] that counts up to [count].
  final int? count;
  final String Function(int)? counted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Theme.of(context).extension<Palette>()!.surface,
      borderRadius: BorderRadius.circular(16),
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
                  child: count == null
                      ? Text(note, style: text.bodySmall)
                      : CountUp(count!, counted!, style: text.bodySmall),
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
    this.action,
    this.highlight = false,
    this.onTap,
  });

  final String title;
  final String note;

  /// Null shows an empty tile.
  final CustomPainter? sticker;

  /// Goes under the note, where large text leaves it room.
  final Widget? action;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Pressable(
      enabled: onTap != null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: sticker != null
            ? CustomPaint(size: const Size.square(40), painter: sticker)
            : Badge(
                isLabelVisible: highlight,
                backgroundColor: Colors.transparent,
                padding: EdgeInsets.zero,
                label: const CatchBadge(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.tileEmpty,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: highlight ? p.action : p.inkMuted,
                      width: highlight ? 2 : 1,
                    ),
                  ),
                ),
              ),
        title: Text(title, style: text.bodyMedium),
        subtitle: action == null
            ? Text(note, style: text.bodySmall)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note, style: text.bodySmall),
                  const SizedBox(height: 8),
                  action!,
                  const SizedBox(height: 4),
                ],
              ),
        trailing: onTap == null
            ? null
            : Icon(Icons.chevron_right, color: p.inkMuted),
        onTap: onTap,
      ),
    );
  }
}
