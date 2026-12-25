import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

enum StopState { finished, current, ahead }

/// One class on the road: its mark, the line to the next one and its card.
/// The line fills as far as the class is done.
class RoadStop extends StatelessWidget {
  const RoadStop({
    super.key,
    required this.state,
    required this.progress,
    required this.isLast,
    required this.child,
  });

  final StopState state;

  /// From 0 to 1.
  final double progress;

  /// Without a line below it.
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: progress),
    duration: motion(context, 300),
    curve: settle,
    builder: (context, filled, child) => CustomPaint(
      painter: _RoadPainter(
        state,
        filled,
        isLast: isLast,
        palette: Theme.of(context).extension<Palette>()!,
      ),
      child: child,
    ),
    child: Padding(
      padding: EdgeInsets.only(left: 32, bottom: isLast ? 0 : 12),
      child: child,
    ),
  );
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(
    this.state,
    this.filled, {
    required this.isLast,
    required this.palette,
  });

  final StopState state;
  final double filled;
  final bool isLast;
  final Palette palette;

  /// The middle of the icon on the card.
  static const _mark = Offset(10, 44);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (!isLast) {
      // Up to the mark of the next stop, which paints over the end.
      final down = Offset(0, size.height);
      canvas.drawLine(_mark, _mark + down, line..color = palette.tileEmpty);
      if (filled > 0) {
        canvas.drawLine(
          _mark,
          _mark + down * filled,
          line..color = palette.tileSage,
        );
      }
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    switch (state) {
      case StopState.finished:
        canvas.drawCircle(_mark, 10, Paint()..color = palette.tileSage);
        canvas.drawPath(
          Path()
            ..moveTo(_mark.dx - 4, _mark.dy)
            ..lineTo(_mark.dx - 1, _mark.dy + 3)
            ..lineTo(_mark.dx + 4, _mark.dy - 3),
          Paint()
            ..color = palette.ground
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case StopState.current:
        canvas.drawCircle(_mark, 10, Paint()..color = palette.ground);
        canvas.drawCircle(_mark, 8.5, ring..color = palette.terracotta);
        canvas.drawCircle(_mark, 4, Paint()..color = palette.terracotta);
      case StopState.ahead:
        canvas.drawCircle(_mark, 8, Paint()..color = palette.ground);
        canvas.drawCircle(
          _mark,
          6,
          ring
            ..strokeWidth = 2
            ..color = palette.inkMuted,
        );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.state != state ||
      old.filled != filled ||
      old.isLast != isLast ||
      old.palette != palette;
}
