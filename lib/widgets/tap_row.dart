import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// A full-width row read as one sentence, with a visible keyboard focus.
class TapRow extends StatefulWidget {
  const TapRow({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.expanded,
    this.isHeader = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool? expanded;
  final bool isHeader;
  final EdgeInsets padding;

  @override
  State<TapRow> createState() => _TapRowState();
}

class _TapRowState extends State<TapRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.label,
    header: widget.isHeader,
    button: widget.onTap != null,
    expanded: widget.expanded,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: InkWell(
      onTap: widget.onTap,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: widget.padding,
        foregroundDecoration: _focused
            ? BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).extension<Palette>()!.action,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(16),
              )
            : null,
        child: widget.child,
      ),
    ),
  );
}

/// A [TapRow] on a card of its own, which shrinks while it is pressed.
class TapCard extends StatelessWidget {
  const TapCard({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.outline,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;

  /// The colour of the border around the one card that leads.
  final Color? outline;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Pressable(
    enabled: onTap != null,
    child: Material(
      color: Theme.of(context).extension<Palette>()!.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: outline == null
            ? BorderSide.none
            : BorderSide(color: outline!, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: TapRow(label: label, onTap: onTap, padding: padding, child: child),
    ),
  );
}
