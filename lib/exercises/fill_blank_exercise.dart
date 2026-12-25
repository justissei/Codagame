import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'tap_piece.dart';

/// Tap tokens into the blanks; reports the fills once all are filled.
class FillBlankExercise extends StatefulWidget {
  const FillBlankExercise({
    super.key,
    required this.step,
    required this.locked,
    required this.onChanged,
    this.random,
  });

  final FillBlankStep step;
  final bool locked;
  final ValueChanged<List<String>?> onChanged;
  final Random? random;

  @override
  State<FillBlankExercise> createState() => _FillBlankExerciseState();
}

class _FillBlankExerciseState extends State<FillBlankExercise> {
  late final List<String> _tokens;
  late final List<String?> _fills;

  @override
  void initState() {
    super.initState();
    _tokens = [...widget.step.tokens]..shuffle(widget.random ?? Random());
    _fills = List.filled(widget.step.blankCount, null);
  }

  void _set(int blank, String? token) {
    setState(() => _fills[blank] = token);
    widget.onChanged(
      _fills.contains(null) ? null : [for (final f in _fills) f!],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final code = Theme.of(context).textTheme.bodyMedium!
        .copyWith(fontFamily: codeFont, fontSize: 14);
    final locked = widget.locked;
    var blank = 0;
    final rows = [
      for (final line in widget.step.template.split('\n'))
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, part)
                in line.split(FillBlankStep.blank).indexed) ...[
              if (i > 0) _blank(blank++, locked),
              // Split after spaces so a long line breaks between words.
              for (final word in part.split(RegExp(r'(?<=\s)(?=\S)')))
                if (word.isNotEmpty) Text(word, style: code),
            ],
          ],
        ),
    ];
    final firstEmpty = _fills.indexOf(null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.tileEmpty,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rows,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _tokens)
              TapPiece(
                text: t,
                code: true,
                semanticsLabel: '$t, ketuk untuk mengisi',
                onTap: locked || firstEmpty < 0
                    ? null
                    : () => _set(_fills.indexOf(null), t),
              ),
          ],
        ),
      ],
    );
  }

  Widget _blank(int i, bool locked) {
    final fill = _fills[i];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: TapPiece(
        text: fill ?? '    ',
        code: true,
        selected: fill == null,
        semanticsLabel: fill == null
            ? 'Kotak ${i + 1} kosong'
            : 'Kotak ${i + 1}: $fill, ketuk untuk mengosongkan',
        onTap: locked || fill == null ? null : () => _set(i, null),
      ),
    );
  }
}
