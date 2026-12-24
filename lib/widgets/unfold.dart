import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

const _duration = Duration(milliseconds: 200);

/// [_duration], or no time at all when the phone's animations are off.
Duration unfoldDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : _duration;

/// [header] with [child] opening under it, pushing down whatever follows.
class Unfold extends StatelessWidget {
  const Unfold({
    super.key,
    required this.open,
    required this.header,
    required this.child,
  });

  final bool open;
  final Widget header;
  final Widget child;

  /// What opens at the bottom of the screen would be out of sight. Stops
  /// where [header] reaches the top, so a long [child] keeps its title.
  void _reveal(BuildContext context) {
    if (!context.mounted) return;
    final position = Scrollable.maybeOf(context)?.position;
    final box = context.findRenderObject();
    if (position == null || box == null) return;
    final viewport = RenderAbstractViewport.of(box);
    final target = math.min(
      viewport.getOffsetToReveal(box, 0).offset,
      viewport.getOffsetToReveal(box, 1).offset,
    );
    if (target <= position.pixels) return;
    final duration = unfoldDuration(context);
    if (duration == Duration.zero) {
      position.jumpTo(target);
    } else {
      position.animateTo(target, duration: duration, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      TweenAnimationBuilder<double>(
        tween: Tween(end: open ? 1 : 0),
        duration: unfoldDuration(context),
        curve: Curves.easeOut,
        onEnd: () {
          if (!open) return;
          WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(context));
        },
        builder: (context, shown, child) => shown == 0
            ? const SizedBox.shrink()
            : ClipRect(
                child: Align(
                  alignment: Alignment.topLeft,
                  heightFactor: shown,
                  child: child,
                ),
              ),
        child: child,
      ),
    ],
  );
}
