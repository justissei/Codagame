import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'tap_row.dart';

/// A card per roadmap to choose the one to follow.
class RoadmapPicker extends StatelessWidget {
  const RoadmapPicker({
    super.key,
    required this.roadmaps,
    required this.selected,
    required this.onPick,
  });

  final List<Roadmap> roadmaps;

  /// Null before the first choice.
  final Roadmap? selected;
  final ValueChanged<Roadmap> onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [for (final r in roadmaps) _card(context, r)],
  );

  Widget _card(BuildContext context, Roadmap roadmap) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final open = roadmap.chapters.isNotEmpty;
    final status = !open
        ? 'Segera hadir'
        : roadmap == selected
        ? 'Dipilih'
        : '${roadmap.chapters.length} kelas';
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: roadmap == selected
            ? BorderSide(color: p.terracotta, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: TapRow(
        label: '${roadmap.title}, $status, ${roadmap.description}',
        onTap: open ? () => onPick(roadmap) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Ends(
                Text(
                  roadmap.title,
                  style: text.titleMedium!.copyWith(
                    color: open ? null : p.inkMuted,
                  ),
                ),
                Text(status, style: text.bodySmall),
              ),
              const SizedBox(height: 4),
              Text(roadmap.description, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
