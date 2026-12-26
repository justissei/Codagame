import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';
import '../widgets/settings_page.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/tap_row.dart';

/// Stiker: every sticker by rarity, opened or not. An opened one can be the
/// profile photo.
class StickersScreen extends StatelessWidget {
  const StickersScreen({
    super.key,
    required this.course,
    required this.progress,
  });

  final Course course;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final photo = photoOf(course, progress);
      final text = Theme.of(context).textTheme;
      return SettingsPage(
        title: 'Stiker',
        fallback: '/rewards',
        children: [
          Panel(
            child: Row(
              children: [
                ProfilePhoto(photo, frame: frameOf(progress), size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Foto profil', style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        photo == null
                            ? 'Ketuk stiker yang sudah terbuka untuk '
                                  'memakainya.'
                            : 'Stiker "${photo.title}". Ketuk lagi '
                                  'stikernya untuk melepas.',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final rarity in Rarity.values) _rarity(context, rarity, photo),
        ],
      );
    },
  );

  Widget _rarity(BuildContext context, Rarity rarity, Sticker? photo) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final all = [
      for (final s in Sticker.values)
        if (s.rarity == rarity) s,
    ];
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Ends(
              Semantics(
                header: true,
                child: Text(rarity.title, style: text.titleMedium),
              ),
              Text(
                '${all.where((s) => s.isOpen(course, progress)).length} dari '
                '${all.length} terbuka',
                style: text.bodySmall,
              ),
            ),
          ),
          for (final s in all) _row(context, s, s == photo),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  static Color _frame(Rarity rarity, Palette p) => switch (rarity) {
    Rarity.common => p.inkMuted,
    Rarity.uncommon => p.tileSage,
    Rarity.rare => p.ice,
    Rarity.epic => p.terracotta,
    Rarity.mythic => p.tileOchre,
  };

  Widget _row(BuildContext context, Sticker s, bool chosen) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final open = s.isOpen(course, progress);
    final note = s.source(course);
    return Pressable(
      enabled: open,
      child: TapRow(
        label:
            '${s.title}. $note. '
            '${chosen
                ? 'Foto profilmu'
                : open
                ? 'Terbuka, pakai jadi foto profil'
                : 'Belum terbuka'}',
        onTap: open ? () => progress.setPhoto(chosen ? null : s.name) : null,
        child: Row(
          children: [
            // The frame shows the rarity; the heading above names it.
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                border: Border.all(
                  width: 2,
                  color: open ? _frame(s.rarity, p) : p.tileEmpty,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: StickerTile(open ? s : null),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: open
                        ? text.bodyMedium
                        : text.bodyMedium?.copyWith(color: p.inkMuted),
                  ),
                  Text(note, style: text.bodySmall),
                ],
              ),
            ),
            if (chosen) Icon(Icons.check, color: p.success),
          ],
        ),
      ),
    );
  }
}
