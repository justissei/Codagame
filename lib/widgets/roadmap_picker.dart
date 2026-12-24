import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'tap_row.dart';
import 'unfold.dart';

/// The roadmap being followed, unfolding into all of them.
class RoadmapPicker extends StatefulWidget {
  const RoadmapPicker({
    super.key,
    required this.roadmaps,
    required this.selected,
  });

  final List<Roadmap> roadmaps;
  final Roadmap selected;

  @override
  State<RoadmapPicker> createState() => _RoadmapPickerState();
}

class _RoadmapPickerState extends State<RoadmapPicker> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final title = 'Roadmap: ${widget.selected.title}';
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: Unfold(
        open: _open,
        header: TapRow(
          label: title,
          expanded: _open,
          onTap: _toggle,
          child: Row(
            children: [
              Expanded(child: Text(title, style: text.titleMedium)),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: unfoldDuration(context),
                child: Icon(Icons.expand_more, color: p.inkMuted),
              ),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final roadmap in widget.roadmaps)
              _row(roadmap, roadmap == widget.selected, p, text),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _row(Roadmap roadmap, bool selected, Palette p, TextTheme text) {
    final status = selected ? 'Dipilih' : 'Segera hadir';
    return TapRow(
      label: '${roadmap.title}, $status, ${roadmap.description}',
      onTap: selected ? _toggle : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Ends(
            Text(
              roadmap.title,
              style: text.bodyMedium!.copyWith(
                color: selected ? null : p.inkMuted,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
            Text(status, style: text.bodySmall),
          ),
          Text(roadmap.description, style: text.bodySmall),
        ],
      ),
    );
  }
}
