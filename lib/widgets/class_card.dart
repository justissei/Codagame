import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';
import 'catch_badge.dart';
import 'progress_bar.dart';
import 'tap_row.dart';

/// A class's icon on a field of its own. With a [tag] it grows from the card
/// into the top of the class page.
class ClassArt extends StatelessWidget {
  const ClassArt(this.icon, {super.key, this.tag, this.muted = false});

  final IconData icon;
  final String? tag;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final art = DecoratedBox(
      decoration: BoxDecoration(
        color: p.tileEmpty,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: FractionallySizedBox(
          heightFactor: 0.6,
          child: FittedBox(
            child: Icon(icon, color: muted ? p.inkMuted : p.ink),
          ),
        ),
      ),
    );
    return tag == null ? art : Hero(tag: tag!, child: art);
  }
}

/// A class or roadmap to open: its icon, its name and how far along it is.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.icon,
    required this.title,
    required this.status,
    required this.onTap,
    this.tag,
    this.soon = false,
    this.locked = false,
    this.wide = false,
    this.isNew = false,
    this.progress = 0,
  });

  final IconData icon;
  final String title;
  final String status;
  final VoidCallback onTap;

  /// See [ClassArt.tag].
  final String? tag;

  /// Only announced.
  final bool soon;

  /// Waits for an earlier class; its page says which.
  final bool locked;

  /// The icon beside the name instead of above it, for a full-width card.
  final bool wide;

  /// Marks a class that was just added.
  final bool isNew;

  /// From 0 to 1; a wide card shows it once the class is started.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final art = SizedBox.square(
      dimension: 56,
      child: ClassArt(icon, tag: tag, muted: soon || locked),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.bodyMedium!.copyWith(
            color: soon || locked ? p.inkMuted : p.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(status, style: text.bodySmall),
        if (wide && progress > 0) ...[
          const SizedBox(height: 8),
          ProgressBar(progress),
        ],
      ],
    );
    return TapCard(
      label:
          '$title, $status${isNew ? ', baru' : ''}${locked ? ', terkunci' : ''}',
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: wide
            ? Row(
                spacing: 16,
                children: [
                  art,
                  Expanded(child: words),
                  if (locked)
                    Icon(Icons.lock_outline, size: 20, color: p.inkMuted),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      art,
                      if (isNew)
                        const Flexible(child: CatchBadge(label: 'Baru')),
                    ],
                  ),
                  words,
                ],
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
