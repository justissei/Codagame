import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

/// A fast start and a soft stop: how everything moves, never linear.
const settle = Curves.easeOutCubic;

/// Like [settle], a touch past the end and back.
const springBack = Curves.easeOutBack;

/// [ms], or no time at all when the phone's animations are off.
Duration motion(BuildContext context, [int ms = 250]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Shrinks [child] as soon as a finger lands on it and lets it spring back.
/// It listens to the touch itself: a button only counts as pressed after a
/// while, so a quick tap would show nothing.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    this.enabled = true,
    this.scale = 0.96,
    required this.child,
  });

  /// For icons and short words, where 0.96 is too little to see.
  static const small = 0.88;

  final bool enabled;
  final double scale;
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  /// The touch that already presses something, so that a button inside a card
  /// does not press the card too. The innermost one hears of it first.
  static int? _taken;

  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
    reverseDuration: const Duration(milliseconds: 250),
  )..addStatusListener(_springBack);
  late final _depth = CurvedAnimation(
    parent: _press,
    curve: settle,
    reverseCurve: springBack.flipped,
  );
  int? _finger;
  Offset _start = Offset.zero;

  void _down(PointerDownEvent e) {
    if (!widget.enabled || e.pointer == _taken) return;
    _taken = e.pointer;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _finger = e.pointer;
    _start = e.position;
    _press.forward();
  }

  void _move(PointerMoveEvent e) {
    // A scroll, not a tap.
    if ((e.position - _start).distance > kTouchSlop) _up(e);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _finger) return;
    _finger = null;
    _springBack(_press.status);
  }

  /// Not before it is all the way down, however short the tap.
  void _springBack(AnimationStatus status) {
    if (status.isCompleted && _finger == null) _press.reverse();
  }

  @override
  void dispose() {
    _depth.dispose();
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: ScaleTransition(
      scale: _depth.drive(Tween(begin: 1, end: widget.scale)),
      child: widget.child,
    ),
  );
}

/// Remembers where the last touch was, for [GrowFromTap].
class TapOrigin extends StatelessWidget {
  const TapOrigin({super.key, required this.child});

  static ({Offset at, DateTime time})? _last;

  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerUp: (e) => _last = (at: e.position, time: DateTime.now()),
    child: child,
  );
}

/// Grows a dialog out of the button that opened it, or out of the middle when
/// something else did, such as the back button.
class GrowFromTap extends StatefulWidget {
  const GrowFromTap({super.key, required this.child});

  final Widget child;

  @override
  State<GrowFromTap> createState() => _GrowFromTapState();
}

class _GrowFromTapState extends State<GrowFromTap> {
  late final Offset? _from = switch (TapOrigin._last) {
    final tap?
        when DateTime.now().difference(tap.time) < const Duration(seconds: 1) =>
      tap.at,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return GrowIn(
      from: _from == null
          ? Alignment.center
          : FractionalOffset.fromOffsetAndSize(_from, size),
      // As large as the screen, so that the alignment is a place on it.
      child: SizedBox.expand(child: widget.child),
    );
  }
}

/// Grows [child] once, out of the point [from].
class GrowIn extends StatelessWidget {
  const GrowIn({super.key, required this.from, required this.child});

  final Alignment from;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.6, end: 1),
    duration: motion(context, 280),
    curve: springBack,
    builder: (_, scale, child) => Transform.scale(
      key: const ValueKey('grow'),
      scale: scale,
      alignment: from,
      child: child,
    ),
    child: child,
  );
}

/// The [index]th of a list whose parts rise in one after the other.
class Rise extends StatefulWidget {
  const Rise(this.index, {super.key, required this.child});

  final int index;
  final Widget child;

  /// [children] with a [Rise] around each.
  static List<Widget> all(Iterable<Widget> children) => [
    for (final (i, child) in children.indexed)
      Rise(i, key: child.key, child: child),
  ];

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  static const _step = 35, _length = 250;

  AnimationController? _moving;
  late CurvedAnimation _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moving != null) return;
    // What is further down would keep the reader waiting.
    final wait = widget.index.clamp(0, 8) * _step;
    final moving = _moving = AnimationController(
      vsync: this,
      duration: motion(context, wait + _length),
    );
    _shown = CurvedAnimation(
      parent: moving,
      curve: Interval(wait / (wait + _length), 1, curve: settle),
    );
    moving.forward();
  }

  @override
  void dispose() {
    _shown.dispose();
    _moving?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: AnimatedBuilder(
      animation: _shown,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 16 * (1 - _shown.value)),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

/// A page slides in a little from the right and fades in.
class SlidePageTransitions extends PageTransitionsBuilder {
  const SlidePageTransitions();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: settle)),
    child: SlideTransition(
      position: animation.drive(
        Tween(
          begin: const Offset(0.12, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: settle)),
      ),
      child: child,
    ),
  );
}
