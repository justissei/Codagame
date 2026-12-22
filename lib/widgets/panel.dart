import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// A flat surface field on the ground: no border, no shadow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
