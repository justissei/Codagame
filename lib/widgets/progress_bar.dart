import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// Climbs to [to], and again from zero each time it comes back on screen.
class _Climb extends StatefulWidget {
  const _Climb({required this.to, required this.builder});

  final double to;
  final Widget Function(double shown) builder;

  @override
  State<_Climb> createState() => _ClimbState();
}

class _ClimbState extends State<_Climb> {
  bool _onScreen = false;
  int _visits = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (onScreen && !_onScreen) _visits++;
    _onScreen = onScreen;
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(_visits),
    tween: Tween(begin: 0, end: widget.to),
    // Long enough to see the numbers go by.
    duration: motion(context, 1000),
    curve: settle,
    builder: (_, shown, _) => widget.builder(shown),
  );
}

/// How far something is, from 0 to 1. Fills up to every new value. Words next
/// to it must say the same, because screen readers skip it.
class ProgressBar extends StatelessWidget {
  const ProgressBar(this.value, {super.key, this.height = 8});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return ExcludeSemantics(
      child: _Climb(
        to: value,
        builder: (shown) => LinearProgressIndicator(
          value: shown,
          minHeight: height,
          borderRadius: BorderRadius.circular(4),
          color: p.progress,
          backgroundColor: p.tileEmpty,
        ),
      ),
    );
  }
}

/// A line of text whose number counts up together with a [ProgressBar].
/// Screen readers hear the last one at once.
class CountUp extends StatelessWidget {
  const CountUp(this.count, this.words, {super.key, this.style});

  final int count;
  final String Function(int count) words;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => _Climb(
    to: count.toDouble(),
    builder: (shown) =>
        Text(words(shown.round()), semanticsLabel: words(count), style: style),
  );
}
