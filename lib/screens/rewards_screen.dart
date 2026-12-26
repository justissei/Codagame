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
import '../widgets/pill_switch.dart';
import '../widgets/progress_bar.dart';
import '../widgets/reward_box.dart';
import '../widgets/row_group.dart';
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
                PillSwitch(
                  options: const {false: 'Hadiah', true: 'Toko'},
                  chosen: _shop,
                  onChanged: (shop) =>
                      context.go(shop ? '/rewards?part=shop' : '/rewards'),
                ),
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
      const SizedBox(height: 24),
      RowGroup(
        title: 'Streak',
        note: days > 0
            ? '$days hari berturut-turut'
            : 'Belum ada streak. Penuhi target harianmu untuk memulai.',
        footer: Text('Pelindung streak: $freezes dari $maxFreezes'),
        children: [
          for (final s in StreakSticker.values)
            _row(
              p,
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
      ),
      const SizedBox(height: 24),
      StudyCalendar(course: course, progress: progress),
      const SizedBox(height: 24),
      RowGroup(
        title: 'Kotak kelas',
        note:
            'Tiap kotak berisi satu tema editor, satu stiker, dan satu '
            'pelindung streak.',
        children: [for (final c in course.chapters) _box(context, c, p)],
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
    final text = Theme.of(context).textTheme;
    return RowGroup(
      footer: nextTier == null
          ? null
          : Text(
              'XP dari pelajaran menaikkan levelmu. Di level ${nextTier.level} '
              'kamu jadi ${nextTier.title} dan dapat stikernya.',
            ),
      children: [
        GroupBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(
                  'Level $level, ${tier.title}',
                  style: text.titleMedium,
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                container: true,
                child: CountUp(
                  xp,
                  (n) => '$n XP, ${end - n} lagi ke level ${level + 1}',
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              ProgressBar((xp - start) / (end - start)),
            ],
          ),
        ),
        _row(
          p,
          title: 'Stiker',
          note: '${open.length} dari ${Sticker.values.length} terbuka',
          sticker: open.isEmpty ? null : painterOf(open.last, p),
          onTap: () => context.push('/stickers'),
        ),
      ],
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
    return _row(
      p,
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

  /// A null [sticker] shows an empty tile.
  Widget _row(
    Palette p, {
    required String title,
    required String note,
    required CustomPainter? sticker,
    Widget? action,
    bool highlight = false,
    VoidCallback? onTap,
  }) => GroupRow(
    title: title,
    note: note,
    action: action,
    onTap: onTap,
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
  );
}
