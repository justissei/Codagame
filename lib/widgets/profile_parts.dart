import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/learner.dart';
import '../logic/profile.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'progress_bar.dart';
import 'row_group.dart';
import 'sticker_tile.dart';

/// Who a profile is about: photo, name, direction, description and stickers.
class ProfileHead extends StatelessWidget {
  const ProfileHead(
    this.course,
    this.who, {
    super.key,
    this.action,
    this.corner,
  });

  final Course course;
  final Learner who;

  /// Under everything else, and at the top right.
  final Widget? action;
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final about = who.about;
    final role = Role.of(about.role);
    final stickers = shownStickers(course, who);
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ProfilePhoto(
                  photoOf(course, who),
                  frame: frameOf(who),
                  size: 112,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  who.name.isEmpty ? 'Belum ada nama' : who.name,
                  textAlign: TextAlign.center,
                  style: who.name.isEmpty
                      ? text.headlineSmall!.copyWith(color: p.inkMuted)
                      : text.headlineSmall,
                ),
              ),
              if (role != null) ...[
                const SizedBox(height: 4),
                Text(
                  role.title,
                  textAlign: TextAlign.center,
                  style: text.labelLarge,
                ),
              ],
              if (about.bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  about.bio,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: p.inkMuted),
                ),
              ],
              if (stickers.isNotEmpty) ...[
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  label: 'Stiker: ${stickers.map((s) => s.title).join(', ')}',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [for (final s in stickers) StickerTile(s)],
                  ),
                ),
              ],
              if (action case final action?) ...[
                const SizedBox(height: 12),
                action,
              ],
            ],
          ),
        ),
        if (corner case final corner?)
          Positioned(top: 0, right: 0, child: corner),
      ],
    );
  }
}

/// What someone reached.
class Achievements extends StatelessWidget {
  const Achievements(this.course, this.who, {super.key});

  final Course course;
  final Learner who;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final value = Theme.of(context).textTheme.headlineSmall!;
    final xp = who.xpIn(course);
    return RowGroup(
      title: 'Pencapaian',
      children: [
        for (final (icon, name, shown) in [
          (
            Icons.local_fire_department_outlined,
            'Streak terpanjang',
            CountUp(who.bestStreak, (n) => '$n hari', style: value),
          ),
          (
            Icons.military_tech_outlined,
            'Rank',
            Text(Tier.of(levelOf(xp)).title, style: value),
          ),
          (Icons.bolt_outlined, 'XP', CountUp(xp, (n) => '$n', style: value)),
        ])
          GroupBox(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: MergeSemantics(
              child: Row(
                spacing: 16,
                children: [
                  Icon(icon, color: p.inkMuted),
                  Expanded(
                    child: Ends(
                      Text(name, style: Theme.of(context).textTheme.bodyMedium),
                      shown,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
