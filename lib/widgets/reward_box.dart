import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../logic/rewards.dart';
import '../theme/palette.dart';

/// Paints a chapter's sticker: a tile with a pattern of its own.
class StickerPainter extends CustomPainter {
  StickerPainter(this.reward, this.palette);

  final Reward reward;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSticker(canvas, Offset.zero & size, reward, palette);

  @override
  bool shouldRepaint(StickerPainter old) =>
      old.reward != reward || old.palette != palette;
}

void paintSticker(Canvas canvas, Rect rect, Reward reward, Palette p) {
  final s = rect.shortestSide;
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)));
  canvas.translate(rect.left, rect.top);
  final whole = Offset.zero & rect.size;
  void fill(Color color, List<(double, double)> points) => canvas.drawPath(
    Path()
      ..addPolygon([for (final (x, y) in points) Offset(x * s, y * s)], true),
    Paint()..color = color,
  );
  void disc(Color color, Offset at, double radius) =>
      canvas.drawCircle(at * s, radius * s, Paint()..color = color);

  switch (reward) {
    // The two angle brackets of a tag.
    case Reward.html:
      canvas.drawRect(whole, Paint()..color = p.tileSage);
      const left = [
        (0.42, 0.18),
        (0.12, 0.5),
        (0.42, 0.82),
        (0.42, 0.6),
        (0.33, 0.5),
        (0.42, 0.4),
      ];
      fill(p.tileOchre, left);
      fill(p.tileOchre, [for (final (x, y) in left) (1 - x, y)]);
    // Colours laid over each other, like style rules.
    case Reward.css:
      canvas.drawRect(whole, Paint()..color = p.tileSage);
      const corner = Offset(0, 1);
      disc(p.terracotta, corner, 0.9);
      disc(p.tileOchre, corner, 0.62);
      disc(p.ground, corner, 0.34);
    // Two halves, on and off.
    case Reward.js:
      canvas.drawRect(whole, Paint()..color = p.tileOchre);
      fill(p.terracotta, [(1, 0), (1, 1), (0, 1)]);
      disc(p.ground, const Offset(0.3, 0.3), 0.14);
      disc(p.tileOchre, const Offset(0.7, 0.7), 0.14);
  }
  canvas.restore();
}

/// Paints a streak sticker, in the same pigments as the chapter stickers.
class StreakStickerPainter extends CustomPainter {
  StreakStickerPainter(this.sticker, this.palette);

  final StreakSticker sticker;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final s = size.shortestSide;
    Paint fill(Color color) => Paint()..color = color;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
    );
    canvas.drawRect(
      Offset.zero & size,
      fill(sticker == StreakSticker.hundred ? p.tileOchre : p.tileSage),
    );
    switch (sticker) {
      // Seven dots, one per day.
      case StreakSticker.week:
        final centre = Offset(s / 2, s / 2);
        canvas.drawCircle(centre, s * 0.12, fill(p.terracotta));
        for (var i = 0; i < 6; i++) {
          final at = centre + Offset.fromDirection(i * math.pi / 3, s * 0.31);
          canvas.drawCircle(at, s * 0.1, fill(p.tileOchre));
        }
      // A crescent moon.
      case StreakSticker.month:
        canvas.drawCircle(Offset(s * 0.48, s / 2), s * 0.34, fill(p.tileOchre));
        canvas.drawCircle(
          Offset(s * 0.64, s * 0.42),
          s * 0.28,
          fill(p.tileSage),
        );
      // Ten by ten squares.
      case StreakSticker.hundred:
        final d = s / 10;
        for (var i = 0; i < 100; i++) {
          if ((i ~/ 10 + i).isOdd) continue;
          canvas.drawRect(
            Rect.fromLTWH(i % 10 * d, i ~/ 10 * d, d, d),
            fill(p.terracotta),
          );
        }
    }
  }

  @override
  bool shouldRepaint(StreakStickerPainter old) =>
      old.sticker != sticker || old.palette != palette;
}

/// A tile whose four flaps fold outward and show the sticker under them.
class RewardBox extends StatelessWidget {
  const RewardBox({super.key, required this.reward, required this.opening});

  final Reward reward;

  /// 0 is closed, 1 is open.
  final Animation<double> opening;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(200),
    painter: _BoxPainter(
      reward,
      Theme.of(context).extension<Palette>()!,
      opening,
    ),
  );
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.reward, this.palette, this.opening)
    : super(repaint: opening);

  final Reward reward;
  final Palette palette;
  final Animation<double> opening;

  @override
  void paint(Canvas canvas, Size size) {
    // The open flaps need as much room again as the box itself.
    final box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width / 2,
      height: size.height / 2,
    );
    if (opening.value > 0) paintSticker(canvas, box, reward, palette);
    final half = box.width / 2;
    // Seen from above, a flap's tip moves from the middle over its edge.
    final reach = half * math.cos(math.pi * opening.value);
    canvas.translate(box.center.dx, box.center.dy);
    for (var side = 0; side < 4; side++) {
      final outside = side.isEven ? palette.tileSage : palette.tileOchre;
      canvas.drawPath(
        Path()
          ..moveTo(-half, -half)
          ..lineTo(half, -half)
          ..lineTo(0, -half + reach)
          ..close(),
        Paint()..color = reach >= 0 ? outside : palette.tileEmpty,
      );
      canvas.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.reward != reward || old.palette != palette || old.opening != opening;
}
