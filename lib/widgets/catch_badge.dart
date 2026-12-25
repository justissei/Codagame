import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// Pops in over something the learner can act on: a dot, or a short [label].
/// What it marks must say the same to screen readers.
class CatchBadge extends StatelessWidget {
  const CatchBadge({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, 300),
        curve: springBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          constraints: const BoxConstraints(minWidth: 10, minHeight: 10),
          padding: label == null
              ? null
              : const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.action,
            borderRadius: BorderRadius.circular(10),
          ),
          child: label == null
              ? null
              : Text(
                  label!,
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: p.onAction,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}
