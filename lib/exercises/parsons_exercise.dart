import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/parsons_order.dart';
import '../logic/shuffle.dart';
import '../theme/motion.dart';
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

  /// Answer slot under a dragged line, for the drop indicator.
  int? _hoverSlot;

  /// The line that last landed in the answer, and a counter to replay its bounce.
  ParsonsLine? _landed;
  int _lands = 0;

  /// Where inside the lifted line the finger holds it.
  Offset _grab = Offset.zero;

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

  void _land(ParsonsLine line) {
    _landed = line;
    _lands++;
  }

  void _hover(int? slot) {
    if (slot != _hoverSlot) setState(() => _hoverSlot = slot);
  }

  /// Space above each answer line. It belongs to that line's drop target.
  static const _gap = 8.0;

  /// Upper half of answer line [i] means the slot above it, lower half below.
  /// [copy] is the top left of the lifted copy, so the finger is at + [_grab].
  int _slotAt(BuildContext box, int i, Offset copy) {
    final r = box.findRenderObject()! as RenderBox;
    final y = r.globalToLocal(copy + _grab).dy;
    return y < (r.size.height + _gap) / 2 ? i : i + 1;
  }

  /// Puts [line] at [slot] of the answer; a drop that changes nothing is ignored.
  void _drop(ParsonsLine line, int slot) {
    final next = placeAt(_answer, line, slot);
    if (listEquals(next, _answer)) return _hover(null);
    _set(() {
      _hoverSlot = null;
      _answer
        ..clear()
        ..addAll(next);
      _land(line);
    });
  }

  bool _accepts(DragTargetDetails<ParsonsLine> _) => !widget.locked;

  /// A piece that can also be held for 300 ms and dragged.
  Widget _draggable(ParsonsLine line, Widget piece) => LayoutBuilder(
    builder: (context, c) => LongPressDraggable<ParsonsLine>(
      data: line,
      delay: const Duration(milliseconds: 300),
      maxSimultaneousDrags: widget.locked ? 0 : 1,
      dragAnchorStrategy: (d, context, position) =>
          _grab = childDragAnchorStrategy(d, context, position),
      onDragStarted: HapticFeedback.selectionClick,
      onDragEnd: (_) => _hover(null),
      feedback: _lifted(
        ConstrainedBox(
          key: const ValueKey('parsons-drag-feedback'),
          constraints: BoxConstraints(maxWidth: c.maxWidth),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: piece,
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: piece),
      child: piece,
    ),
  );

  /// The line under the finger shrinks a little, so it reads as picked up.
  Widget _lifted(Widget copy) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 1, end: 0.94),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120),
    curve: settle,
    builder: (_, v, child) => Transform.scale(
      key: const ValueKey('parsons-lift'),
      scale: v,
      alignment: Alignment.topLeft,
      origin: _grab,
      child: child,
    ),
    child: copy,
  );

  /// The line that just landed springs from 0.92 to full size.
  Widget _bounce(ParsonsLine line, Widget piece) {
    if (line != _landed) return piece;
    return TweenAnimationBuilder<double>(
      key: ValueKey(_lands),
      tween: Tween(begin: 0.92, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 400),
      curve: Curves.elasticOut,
      builder: (_, v, child) => Transform.scale(
        key: const ValueKey('parsons-bounce'),
        scale: v,
        child: child,
      ),
      child: piece,
    );
  }

  /// A 2 px bar in the gap where a dragged line would land.
  Widget _slotBar(int slot, Palette p, {bool below = false}) => Positioned(
    top: below ? null : -5,
    bottom: below ? -5 : null,
    left: 0,
    right: 0,
    child: SizedBox(
      key: ValueKey('parsons-slot-$slot'),
      height: 2,
      child: ColoredBox(color: p.action),
    ),
  );

  Widget _answerLine(int i, ParsonsLine l, Palette p) {
    final piece = TapPiece(
      leading: '${i + 1}',
      text: l.code,
      code: true,
      semanticsLabel: 'Baris ${i + 1}: ${l.code}, ketuk untuk mengembalikan',
      onTap: widget.locked ? null : () => _set(() => _answer.removeAt(i)),
    );
    final last = i == _answer.length - 1;
    return Builder(
      builder: (box) => DragTarget<ParsonsLine>(
        onWillAcceptWithDetails: _accepts,
        onAcceptWithDetails: (d) => _drop(d.data, _slotAt(box, i, d.offset)),
        onMove: (d) => _hover(_slotAt(box, i, d.offset)),
        onLeave: (_) => _hover(null),
        builder: (context, _, _) => Padding(
          padding: const EdgeInsets.fromLTRB(8, _gap, 8, 0),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _bounce(l, _draggable(l, piece)),
              if (_hoverSlot == i) _slotBar(i, p),
              if (last && _hoverSlot == i + 1) _slotBar(i + 1, p, below: true),
            ],
          ),
        ),
      ),
    );
  }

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
          onMove: (_) => _hover(_answer.length),
          onLeave: (_) => _hover(null),
          builder: (context, _, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: p.tileEmpty,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: _answer.isEmpty
                  ? const EdgeInsets.all(8)
                  : const EdgeInsets.only(bottom: 8),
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
                        for (final (i, l) in _answer.indexed)
                          _answerLine(i, l, p),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DragTarget<ParsonsLine>(
          onWillAcceptWithDetails: (d) =>
              _accepts(d) && _answer.contains(d.data),
          onAcceptWithDetails: (d) => _set(() {
            _hoverSlot = null;
            _answer.remove(d.data);
          }),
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
                        onTap: locked
                            ? null
                            : () => _set(() {
                                _answer.add(l);
                                _land(l);
                              }),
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
