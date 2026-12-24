import 'package:material_ui/material_ui.dart';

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
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool? expanded;
  final bool isHeader;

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        foregroundDecoration: _focused
            ? BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).extension<Palette>()!.action,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(6),
              )
            : null,
        child: widget.child,
      ),
    ),
  );
}
