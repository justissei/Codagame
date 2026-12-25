import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// A flat surface field on the ground: no border, no shadow.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      // Otherwise a screen reader joins loose texts and reads them before the
      // controls and tiles between them.
      child: Semantics(
        explicitChildNodes: true,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}
