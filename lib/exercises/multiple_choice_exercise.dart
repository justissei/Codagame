import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import 'tap_piece.dart';

/// Tap one choice; reports `[choiceId]`.
class MultipleChoiceExercise extends StatefulWidget {
  const MultipleChoiceExercise({
    super.key,
    required this.step,
    required this.locked,
    required this.onChanged,
  });

  final MultipleChoiceStep step;
  final bool locked;
  final ValueChanged<List<String>?> onChanged;

  @override
  State<MultipleChoiceExercise> createState() => _MultipleChoiceExerciseState();
}

class _MultipleChoiceExerciseState extends State<MultipleChoiceExercise> {
  String? _picked;

  @override
  Widget build(BuildContext context) => Semantics(
    explicitChildNodes: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in widget.step.choices) ...[
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: _picked == c.id,
            child: TapPiece(
              text: c.text,
              semanticsLabel: c.text,
              selected: _picked == c.id,
              onTap: widget.locked
                  ? null
                  : () {
                      setState(() => _picked = c.id);
                      widget.onChanged([c.id]);
                    },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ),
  );
}
