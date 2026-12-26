import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../logic/shop.dart';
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
/// A [frame] takes its room from the photo, so [size] stays the whole.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto(this.sticker, {super.key, this.frame, this.size = 48});

  final Sticker? sticker;
  final ShopItem? frame;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget photo(double size) => ClipOval(
      child: StickerTile(sticker, icon: Icons.person_outline, size: size),
    );
    return switch (frame) {
      null => photo(size),
      final frame => CustomPaint(
        painter: FramePainter(frame, Theme.of(context).extension<Palette>()!),
        child: Padding(
          padding: EdgeInsets.all(size * FramePainter.width),
          child: photo(size * (1 - 2 * FramePainter.width)),
        ),
      ),
    };
  }
}

/// Paints a frame around the profile photo.
class FramePainter extends CustomPainter {
  FramePainter(this.frame, this.palette);

  /// Of the whole, on each side.
  static const width = 0.13;

  final ShopItem frame;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final r = size.shortestSide / 2;
    final photo = r * (1 - 2 * width);
    final band = Rect.fromCircle(center: Offset.zero, radius: (r + photo) / 2);
    canvas.translate(size.width / 2, size.height / 2);
    void disc(Color color, double radius) =>
        canvas.drawCircle(Offset.zero, radius, Paint()..color = color);

    switch (frame) {
      // Two lines, one inside the other.
      case ShopItem.garis:
        disc(p.terracotta, r);
        disc(p.tileOchre, (r + photo) / 2);
      // Tiles laid in a ring.
      case ShopItem.ubin:
        const tiles = 16;
        for (var i = 0; i < tiles; i++) {
          canvas.drawArc(
            band,
            i * 2 * math.pi / tiles,
            2 * math.pi / tiles,
            false,
            Paint()
              ..color = i.isEven ? p.terracotta : p.tileOchre
              ..style = PaintingStyle.stroke
              ..strokeWidth = r - photo,
          );
        }
      // Rays, long and short in turn.
      case ShopItem.sinar:
        _rays(canvas, p.tileOchre, 12, photo, r, math.pi / 12);
        _rays(canvas, p.terracotta, 12, photo, r);
        disc(p.terracotta, photo * 1.06);
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(FramePainter old) =>
      old.frame != frame || old.palette != palette;
}

/// Triangles around the middle, from a ring at [from] out to [to].
void _rays(
  Canvas canvas,
  Color color,
  int count,
  double from,
  double to, [
  double turn = 0,
]) {
  final half = math.pi / count * 0.9;
  for (var i = 0; i < count; i++) {
    final at = turn + i * 2 * math.pi / count;
    canvas.drawPath(
      Path()..addPolygon([
        Offset.fromDirection(at - half, from),
        Offset.fromDirection(at, to),
        Offset.fromDirection(at + half, from),
      ], true),
      Paint()..color = color,
    );
  }
}

CustomPainter painterOf(Sticker sticker, Palette p) => switch (sticker) {
  Sticker(:final box?) => StickerPainter(box, p),
  Sticker(:final finished?) => ClassStickerPainter(finished, p),
  Sticker(:final streak?) => StreakStickerPainter(streak, p),
  Sticker(:final tier?) => TierStickerPainter(tier, p),
  Sticker(:final shop?) => ShopStickerPainter(shop, p),
  _ => TilePainter(TileState.finished, p),
};

/// Paints the sticker of a finished class, its name on a band, or of a mini
/// project, a small picture of what was made.
class ClassStickerPainter extends CustomPainter {
  ClassStickerPainter(this.sticker, this.palette);

  final ClassSticker sticker;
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
    void disc(Color color, double x, double y, double r) =>
        canvas.drawCircle(Offset(x * s, y * s), r * s, Paint()..color = color);
    void band(IconData name) {
      box(p.terracotta, 0, 0.29, 1, 0.42);
      final text = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(name.codePoint),
          style: TextStyle(
            fontFamily: name.fontFamily,
            fontSize: s * 0.84,
            color: p.ground,
          ),
        ),
      )..layout();
      text.paint(canvas, Offset((s - text.width) / 2, (s - text.height) / 2));
      text.dispose();
    }

    switch (sticker) {
      // Elements inside elements.
      case ClassSticker.html:
        box(p.tileSage, 0, 0, 1, 1);
        box(p.tileOchre, 0.1, 0.1, 0.8, 0.8);
        box(p.tileSage, 0.2, 0.2, 0.6, 0.6);
        band(Icons.html);
      // Layers of colour.
      case ClassSticker.css:
        box(p.tileOchre, 0, 0, 1, 1);
        disc(p.tileSage, 0.5, 0.5, 0.48);
        disc(p.tileOchre, 0.5, 0.5, 0.36);
        band(Icons.css);
      // Two states.
      case ClassSticker.js:
        box(p.tileSage, 0, 0, 1, 1);
        box(p.tileOchre, 0.5, 0, 0.5, 0.5);
        box(p.tileOchre, 0, 0.5, 0.5, 0.5);
        band(Icons.javascript);
      // A photo with a name and two lines under it.
      case ClassSticker.profilePage:
        box(p.tileSage, 0, 0, 1, 1);
        box(p.ground, 0.2, 0.12, 0.6, 0.76);
        disc(p.terracotta, 0.5, 0.36, 0.14);
        box(p.tileOchre, 0.3, 0.58, 0.4, 0.08);
        box(p.tileSage, 0.3, 0.72, 0.4, 0.05);
      // A big opening with a button, and three columns.
      case ClassSticker.landingPage:
        box(p.tileOchre, 0, 0, 1, 1);
        box(p.ground, 0.12, 0.12, 0.76, 0.76);
        box(p.terracotta, 0.12, 0.12, 0.76, 0.42);
        box(p.tileOchre, 0.36, 0.34, 0.28, 0.1);
        for (final x in [0.2, 0.42, 0.64]) {
          box(p.tileSage, x, 0.62, 0.16, 0.18);
        }
      // Two things done, one to go.
      case ClassSticker.todoList:
        box(p.tileSage, 0, 0, 1, 1);
        box(p.ground, 0.16, 0.12, 0.68, 0.76);
        for (final (i, y) in [0.22, 0.43, 0.64].indexed) {
          box(p.terracotta, 0.24, y, 0.14, 0.14);
          if (i == 2) box(p.ground, 0.275, y + 0.035, 0.07, 0.07);
          box(p.tileOchre, 0.46, y + 0.035, 0.3, 0.07);
        }
    }
  }

  @override
  bool shouldRepaint(ClassStickerPainter old) =>
      old.sticker != sticker || old.palette != palette;
}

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

/// Paints a sticker from the shop, in the same pigments as the others.
class ShopStickerPainter extends CustomPainter {
  ShopStickerPainter(this.item, this.palette);

  final ShopItem item;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final s = size.shortestSide;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = item == ShopItem.daun ? p.tileOchre : p.tileSage,
    );
    canvas.scale(s);
    void shape(Color color, List<(double, double)> points) => canvas.drawPath(
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true),
      Paint()..color = color,
    );

    switch (item) {
      // Two waves, one in front of the other.
      case ShopItem.riak:
        for (final (color, y, x) in [
          (p.tileOchre, 0.42, -0.25),
          (p.terracotta, 0.7, 0.0),
        ]) {
          final wave = Path()..moveTo(x, y);
          for (var i = 0; i < 5; i++) {
            wave.relativeQuadraticBezierTo(
              0.125,
              i.isEven ? -0.22 : 0.22,
              0.25,
              0,
            );
          }
          canvas.drawPath(
            wave
              ..lineTo(1.25, 1)
              ..lineTo(x, 1)
              ..close(),
            Paint()..color = color,
          );
        }
      // One leaf with its veins.
      case ShopItem.daun:
        canvas.drawPath(
          Path()
            ..moveTo(0.16, 0.84)
            ..quadraticBezierTo(0.06, 0.16, 0.84, 0.16)
            ..quadraticBezierTo(0.94, 0.84, 0.16, 0.84),
          Paint()..color = p.tileSage,
        );
        final vein = Paint()
          ..color = p.terracotta
          ..strokeWidth = 0.05
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(0.1, 0.9), const Offset(0.7, 0.3), vein);
        for (final at in [0.36, 0.52]) {
          canvas
            ..drawLine(Offset(at, 1 - at), Offset(at, 0.8 - at), vein)
            ..drawLine(Offset(at, 1 - at), Offset(at + 0.2, 1 - at), vein);
        }
      // A lighthouse with its beams.
      case ShopItem.mercusuar:
        shape(p.tileOchre, [(0.5, 0.27), (0, 0.08), (0, 0.46)]);
        shape(p.tileOchre, [(0.5, 0.27), (1, 0.08), (1, 0.46)]);
        shape(p.terracotta, [(0.5, 0.06), (0.66, 0.2), (0.34, 0.2)]);
        shape(p.ground, [(0.4, 0.2), (0.6, 0.2), (0.6, 0.35), (0.4, 0.35)]);
        shape(p.terracotta, [(0.38, 0.35), (0.62, 0.35), (0.72, 1), (0.28, 1)]);
        shape(p.ground, [
          (0.35, 0.55),
          (0.65, 0.55),
          (0.68, 0.73),
          (0.32, 0.73),
        ]);
      // A sun with short and long rays.
      case ShopItem.matahari:
        canvas.translate(0.5, 0.5);
        _rays(canvas, p.terracotta, 8, 0.2, 0.46, math.pi / 8);
        _rays(canvas, p.tileOchre, 8, 0.2, 0.46);
        canvas
          ..drawCircle(Offset.zero, 0.24, Paint()..color = p.tileOchre)
          ..drawCircle(Offset.zero, 0.15, Paint()..color = p.terracotta);
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(ShopStickerPainter old) =>
      old.item != item || old.palette != palette;
}
