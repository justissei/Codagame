import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

enum TileState { empty, next, finished }

TileState tileStateAt(int index, {required int done, required int total}) {
  final d = done.clamp(0, total);
  if (index < d) return TileState.finished;
  return index == d ? TileState.next : TileState.empty;
}

/// One chapter's progress as a floor of tiles, five per row.
class TileFloor extends StatelessWidget {
  const TileFloor({
    super.key,
    required this.label,
    required this.done,
    required this.total,
  });

  final String label;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return Semantics(
      label: '$label, ${done.clamp(0, total)} dari $total pelajaran selesai',
      excludeSemantics: true,
      child: GridView.count(
        crossAxisCount: 5,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < total; i++)
            CustomPaint(
              painter: TilePainter(tileStateAt(i, done: done, total: total), p),
            ),
        ],
      ),
    );
  }
}

/// Paints one tile: plain when empty, terracotta outline when next,
/// the sage and ochre tegel motif when finished.
class TilePainter extends CustomPainter {
  TilePainter(this.state, this.palette);

  final TileState state;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final tile = RRect.fromRectAndRadius(rect, const Radius.circular(2));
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
