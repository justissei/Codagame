import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// Breathes slowly while something loads, and is still under reduce-motion.
class Breathing extends StatefulWidget {
  const Breathing({super.key, required this.child});

  final Widget child;

  @override
  State<Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<Breathing>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context)
        ? _breath.stop()
        : _breath.repeat(reverse: true);
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _breath.drive(
      Tween(
        begin: 1.0,
        end: 0.55,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
    ),
    child: widget.child,
  );
}

/// The boxes of Beranda, where its content is about to rise in.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    Widget block(double height, {double? width, double radius = 16}) => Align(
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
    return SafeArea(
      child: Breathing(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      block(28, width: 160, radius: 8),
                      block(48, width: 48, radius: 24),
                    ],
                  ),
                  const SizedBox(height: 24),
                  block(270),
                  const SizedBox(height: 12),
                  block(200),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Grey lines over the learner's page until it is there; they stretch away
/// into it.
class PageSkeleton extends StatelessWidget {
  const PageSkeleton({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: loading ? 1 : 0,
      duration: motion(context),
      curve: settle,
      child: AnimatedScale(
        scale: loading ? 1 : 1.08,
        alignment: Alignment.topLeft,
        duration: motion(context),
        curve: settle,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              for (final (width, height) in [
                (0.5, 20.0),
                (0.9, 12.0),
                (0.7, 12.0),
              ])
                FractionallySizedBox(
                  widthFactor: width,
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      // The page is white in both themes.
                      color: Palette.light.tileEmpty,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
