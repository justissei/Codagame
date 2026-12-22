import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/parsons_order.dart';
import '../logic/shuffle.dart';
import '../theme/palette.dart';
import 'tap_piece.dart';

/// Tap or hold-and-drag lines into order; reports the ids, or null when empty.
class ParsonsExercise extends StatefulWidget {
  const ParsonsExercise({
    super.key,
    required this.step,
    required this.locked,
    required this.onChanged,
    this.random,
  });

  final ParsonsStep step;
  final bool locked;
  final ValueChanged<List<String>?> onChanged;
  final Random? random;

  @override
  State<ParsonsExercise> createState() => _ParsonsExerciseState();
}

class _ParsonsExerciseState extends State<ParsonsExercise> {
  late final List<ParsonsLine> _pool;
  final List<ParsonsLine> _answer = [];

  @override
  void initState() {
    super.initState();
    _pool = shuffleUnsolved(
      widget.step.lines,
      widget.random ?? Random(),
      (o) => widget.step.readsSolved([for (final l in o) l.id]),
    );
  }

  void _set(void Function() change) {
    setState(change);
    widget.onChanged(_answer.isEmpty ? null : [for (final l in _answer) l.id]);
  }

  /// Puts [line] at [slot] of the answer; a drop that changes nothing is ignored.
  void _drop(ParsonsLine line, int slot) {
    final next = placeAt(_answer, line, slot);
    if (listEquals(next, _answer)) return;
    _set(
      () => _answer
        ..clear()
        ..addAll(next),
    );
  }

  /// A piece that can also be held for 300 ms and dragged.
  Widget _draggable(ParsonsLine line, Widget piece) => LayoutBuilder(
    builder: (context, c) => LongPressDraggable<ParsonsLine>(
      data: line,
      delay: const Duration(milliseconds: 300),
      maxSimultaneousDrags: widget.locked ? 0 : 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: HapticFeedback.selectionClick,
      feedback: ConstrainedBox(
        key: const ValueKey('parsons-drag-feedback'),
        constraints: BoxConstraints(maxWidth: c.maxWidth),
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(6),
          child: piece,
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: piece),
      child: piece,
    ),
  );

  bool _accepts(DragTargetDetails<ParsonsLine> _) => !widget.locked;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final locked = widget.locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DragTarget<ParsonsLine>(
          onWillAcceptWithDetails: _accepts,
          onAcceptWithDetails: (d) => _drop(d.data, _answer.length),
          builder: (context, _, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: p.tileEmpty,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _answer.isEmpty
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Center(
                        child: Text(
                          'Ketuk atau tahan baris di bawah untuk menyusun',
                          style: text.bodyMedium!.copyWith(color: p.inkMuted),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, l) in _answer.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Builder(
                            builder: (box) => DragTarget<ParsonsLine>(
                              onWillAcceptWithDetails: _accepts,
                              // Upper half drops above this line, lower half below.
                              onAcceptWithDetails: (d) {
                                final r = box.findRenderObject()! as RenderBox;
                                final y = r.globalToLocal(d.offset).dy;
                                _drop(
                                  d.data,
                                  y < r.size.height / 2 ? i : i + 1,
                                );
                              },
                              builder: (context, _, _) => _draggable(
                                l,
                                TapPiece(
                                  leading: '${i + 1}',
                                  text: l.code,
                                  code: true,
                                  semanticsLabel:
                                      'Baris ${i + 1}: ${l.code}, ketuk untuk mengembalikan',
                                  onTap: locked
                                      ? null
                                      : () => _set(() => _answer.removeAt(i)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DragTarget<ParsonsLine>(
          onWillAcceptWithDetails: (d) =>
              _accepts(d) && _answer.contains(d.data),
          onAcceptWithDetails: (d) => _set(() => _answer.remove(d.data)),
          builder: (context, _, _) => ConstrainedBox(
            // Never 0 tall, so a line can always be dropped back.
            constraints: const BoxConstraints(minHeight: 48),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in _pool)
                  if (!_answer.contains(l))
                    _draggable(
                      l,
                      TapPiece(
                        text: l.code,
                        code: true,
                        semanticsLabel: '${l.code}, ketuk untuk memasukkan',
                        onTap: locked ? null : () => _set(() => _answer.add(l)),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
