import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

enum TileState { empty, next, finished }

/// Paints one tile: plain when empty, terracotta outline when next,
/// the sage and ochre tegel motif when finished.
class TilePainter extends CustomPainter {
  TilePainter(this.state, this.palette);

  final TileState state;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final tile = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    final fill = Paint();
    switch (state) {
      case TileState.empty:
        canvas.drawRRect(tile, fill..color = palette.tileEmpty);
      case TileState.next:
        canvas.drawRRect(tile, fill..color = palette.surface);
        canvas.drawRRect(
          tile.deflate(1),
          Paint()
            ..color = palette.terracotta
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case TileState.finished:
        final side = math.min(size.width, size.height);
        canvas.save();
        canvas.clipRRect(tile);
        canvas.drawRect(rect, fill..color = palette.tileSage);
        fill.color = palette.tileOchre;
        canvas.drawCircle(Offset.zero, side * 0.38, fill);
        canvas.drawCircle(size.bottomRight(Offset.zero), side * 0.38, fill);
        canvas.drawCircle(
          size.center(Offset.zero),
          side * 0.2,
          fill..color = palette.ground,
        );
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(TilePainter old) =>
      old.state != state || old.palette != palette;
}
