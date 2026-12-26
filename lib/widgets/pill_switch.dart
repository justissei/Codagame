import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// One choice out of a few short ones, side by side in an outlined capsule. A
/// second capsule sits behind the chosen one and slides to the next.
class PillSwitch<T> extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.options,
    required this.chosen,
    required this.onChanged,
    this.label,
  });

  /// What each value is called on the button.
  final Map<T, String> options;
  final T chosen;
  final ValueChanged<T> onChanged;

  /// What a screen reader says for a value, when its name is not enough.
  final String Function(T value)? label;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final style = Theme.of(context).textTheme.labelLarge!;
    final index = options.keys.toList().indexOf(chosen);
    ShapeDecoration capsule(Color fill, [Color? line]) => ShapeDecoration(
      color: fill,
      shape: StadiumBorder(side: BorderSide(color: line ?? p.inkMuted)),
    );
    return Container(
      // 3 and not 4: five choices stay 48 wide on a 320 phone.
      padding: const EdgeInsets.all(3),
      decoration: capsule(p.surface, p.tileEmpty),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: Alignment(index * 2 / (options.length - 1) - 1, 0),
              duration: motion(context),
              curve: settle,
              child: FractionallySizedBox(
                widthFactor: 1 / options.length,
                heightFactor: 1,
                child: DecoratedBox(
                  key: const ValueKey('pill'),
                  decoration: capsule(p.tileEmpty),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (final MapEntry(key: value, value: name) in options.entries)
                  Expanded(
                    child: Semantics(
                      container: true,
                      button: true,
                      selected: value == chosen,
                      inMutuallyExclusiveGroup: true,
                      label: label?.call(value) ?? name,
                      onTap: () => onChanged(value),
                      excludeSemantics: true,
                      child: Pressable(
                        scale: Pressable.small,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => onChanged(value),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            // Large text would break a name in two.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                name,
                                style: value == chosen
                                    ? style
                                    : style.copyWith(color: p.inkMuted),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
