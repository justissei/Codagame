import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/panel.dart';
import '../widgets/row_group.dart';
import '../widgets/settings_page.dart';
import '../widgets/sticker_tile.dart';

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
    final all = [
      for (final s in Sticker.values)
        if (s.rarity == rarity) s,
    ];
    return RowGroup(
      title: rarity.title,
      note:
          '${all.where((s) => s.isOpen(course, progress)).length} dari '
          '${all.length} terbuka',
      children: [for (final s in all) _row(context, s, s == photo)],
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
    final open = s.isOpen(course, progress);
    final note = s.source(course);
    return GroupRow(
      label:
          '${s.title}. $note. '
          '${chosen
              ? 'Foto profilmu'
              : open
              ? 'Terbuka, pakai jadi foto profil'
              : 'Belum terbuka'}',
      title: s.title,
      muted: !open,
      note: note,
      onTap: open ? () => progress.setPhoto(chosen ? null : s.name) : null,
      // The frame shows the rarity; the heading above names it.
      leading: Container(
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
      trailing: chosen ? Icon(Icons.check, color: p.success) : const SizedBox(),
    );
  }
}
