import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// A class or roadmap to open: its icon, its name and how far along it is.
class ClassCard extends StatefulWidget {
  const ClassCard({
    super.key,
    required this.icon,
    required this.title,
    required this.status,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String status;

  /// Null for something that is only announced.
  final VoidCallback? onTap;

  @override
  State<ClassCard> createState() => _ClassCardState();
}

class _ClassCardState extends State<ClassCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final color = widget.onTap == null ? p.inkMuted : p.ink;
    return Semantics(
      container: true,
      label: '${widget.title}, ${widget.status}',
      button: widget.onTap != null,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: _focused
              ? BorderSide(color: p.action, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(widget.icon, size: 32, color: color),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  style: text.bodyMedium!.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(widget.status, style: text.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [cards] side by side: two on a phone, up to four on a wide screen, and one
/// when large text needs the room. Cards in a row are equally high.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          constraints.maxWidth ~/ MediaQuery.textScalerOf(context).scale(130);
      final n = min(4, max(1, columns));
      return Column(
        spacing: 12,
        children: [
          for (var row = 0; row < cards.length; row += n)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (var i = row; i < row + n; i++)
                    Expanded(
                      child: i < cards.length
                          ? Rise(i, key: cards[i].key, child: cards[i])
                          : const SizedBox(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
