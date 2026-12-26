import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'progress_bar.dart';

/// An amount of keping beside its coin: a small tile standing on its corner.
class Coins extends StatelessWidget {
  const Coins(this.amount, {super.key, this.style, this.counts = true});

  final int amount;
  final TextStyle? style;

  /// Whether it counts up to the amount; a price stands still.
  final bool counts;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final style = this.style ?? Theme.of(context).textTheme.bodySmall!;
    return Semantics(
      label: '$amount keping',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          CustomPaint(
            size: Size.square(
              MediaQuery.textScalerOf(context).scale(style.fontSize!),
            ),
            painter: _CoinPainter(p),
          ),
          if (counts)
            CountUp(amount, (n) => '$n', style: style)
          else
            Text('$amount', style: style),
        ],
      ),
    );
  }
}

class _CoinPainter extends CustomPainter {
  _CoinPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide / math.sqrt2;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..rotate(math.pi / 4);
    void tile(Color color, double side) => canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      Paint()..color = color,
    );
    tile(palette.terracotta, side);
    tile(palette.tileOchre, side * 0.5);
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.palette != palette;
}
