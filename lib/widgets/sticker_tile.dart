import 'package:material_ui/material_ui.dart';

import '../logic/stickers.dart';
import '../theme/palette.dart';
import 'reward_box.dart';
import 'tile_floor.dart';

/// A sticker as a square tile, or an empty tile with [icon] when null.
class StickerTile extends StatelessWidget {
  const StickerTile(
    this.sticker, {
    super.key,
    this.icon = Icons.lock_outline,
    this.size = 48,
  });

  final Sticker? sticker;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return SizedBox.square(
      dimension: size,
      child: switch (sticker) {
        null => DecoratedBox(
          decoration: BoxDecoration(
            color: p.tileEmpty,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: size / 2, color: p.inkMuted),
        ),
        final s => CustomPaint(painter: painterOf(s, p)),
      },
    );
  }
}

/// The sticker chosen as profile photo, cut to a circle; a person when null.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto(this.sticker, {super.key, this.size = 48});

  final Sticker? sticker;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: StickerTile(sticker, icon: Icons.person_outline, size: size),
  );
}

CustomPainter painterOf(Sticker sticker, Palette p) => switch (sticker) {
  Sticker(:final box?) => StickerPainter(box, p),
  Sticker(:final streak?) => StreakStickerPainter(streak, p),
  Sticker(:final tier?) => TierStickerPainter(tier, p),
  _ => TilePainter(TileState.finished, p),
};

/// Paints a tier's sticker, in the same pigments as the others.
class TierStickerPainter extends CustomPainter {
  TierStickerPainter(this.tier, this.palette);

  final Tier tier;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final s = size.shortestSide;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
    );
    void box(Color color, double x, double y, double w, double h) =>
        canvas.drawRect(
          Rect.fromLTWH(x * s, y * s, w * s, h * s),
          Paint()..color = color,
        );
    void arch(Color color, double half) => canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB((0.5 - half) * s, (0.62 - half) * s, (0.5 + half) * s, s),
        topLeft: Radius.circular(half * s),
        topRight: Radius.circular(half * s),
      ),
      Paint()..color = color,
    );

    switch (tier) {
      // Has no sticker: everyone starts here.
      case Tier.pemula:
        break;
      // Two pieces that fit into each other.
      case Tier.perakit:
        box(p.tileSage, 0, 0, 1, 1);
        box(p.tileOchre, 0.18, 0.18, 0.64, 0.64);
        box(p.terracotta, 0.5, 0.18, 0.32, 0.64);
        box(p.terracotta, 0.36, 0.4, 0.14, 0.2);
      // Bands woven over and under.
      case Tier.perajin:
        box(p.tileSage, 0, 0, 1, 1);
        for (final x in [0.1, 0.4, 0.7]) {
          box(p.tileOchre, x, 0, 0.2, 1);
        }
        for (final (row, y) in [0.1, 0.4, 0.7].indexed) {
          for (var i = 0; i < 3; i++) {
            if ((row + i).isEven) {
              box(p.terracotta, i * 0.3 + 0.03, y, 0.34, 0.2);
            }
          }
        }
      // A brick wall.
      case Tier.pembangun:
        box(p.tileOchre, 0, 0, 1, 1);
        for (var row = 0; row < 4; row++) {
          for (var i = 0; i < 3; i++) {
            box(
              i == row % 3 ? p.tileSage : p.terracotta,
              i * 0.5 - (row.isOdd ? 0.25 : 0) + 0.02,
              row * 0.25 + 0.02,
              0.46,
              0.21,
            );
          }
        }
      // Arches inside each other.
      case Tier.arsitek:
        box(p.tileSage, 0, 0, 1, 1);
        arch(p.tileOchre, 0.42);
        arch(p.terracotta, 0.29);
        arch(p.ground, 0.16);
    }
  }

  @override
  bool shouldRepaint(TierStickerPainter old) =>
      old.tier != tier || old.palette != palette;
}
