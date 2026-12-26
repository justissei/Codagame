import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// Long enough to see the numbers go by.
const _climb = 1000;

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
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: motion(context, _climb),
        curve: settle,
        builder: (_, shown, _) => LinearProgressIndicator(
          value: shown,
          minHeight: height,
          borderRadius: BorderRadius.circular(4),
          color: p.tileSage,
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
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: count.toDouble()),
    duration: motion(context, _climb),
    curve: settle,
    builder: (_, shown, _) =>
        Text(words(shown.round()), semanticsLabel: words(count), style: style),
  );
}
