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
  canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)));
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
