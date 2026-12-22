# Parsons: drag and drop on top of tapping

Short design. Owner request (2026-12-22): "susun baris kode dibuat drag n drop", then "bisa di ketuk dan di tahan".

## Why

Tapping works, but arranging lines by dragging them feels more natural to beginners and matches what they expect from "susun". Tapping stays, because `CLAUDE.md` requires every exercise to be finishable with taps only (M2 check).

## Approaches

- **A. Full drag (chosen by the owner).** Hold a line to pick it up, from the pool or the answer. Drop it at any spot in the answer, between other lines, or drop it back on the pool. Taps keep working as now.
- **B. Drag only to reorder inside the answer.** Lines still enter the answer by tapping. Less code (Flutter's reorderable list), but it feels half done, so it was rejected.

## Behaviour

- Press and hold a line for about 0.3 s to pick it up. A shorter hold would grab lines while the learner scrolls the page. The phone vibrates lightly on pickup.
- The picked line follows the finger, slightly raised (shadow). Its old spot stays as a faded placeholder until the drop.
- Over the answer area, a 2 px line in the action colour marks where the line will land: between lines, at the top, or at the end.
- Drop in the answer: the line goes at that spot. Drop on the pool: it goes back to the pool. Drop anywhere else: nothing changes.
- A drop counts as an edit, like a tap: it clears the "Belum tepat" feedback and keeps any revealed hints.
- Locked (after a correct answer): no tap, no drag.
- **Bounce (experimental, owner request):** a line that lands in the answer, by drop or by tap, scales from 0.92 to 1 with a short elastic spring (about 400 ms). Off when the phone asks for reduced motion. The owner judges it on the phone and may drop it.
- The pool keeps its shuffled order. A returned line goes back to its own spot in the pool, the same as with tapping.
- The empty answer area reads "Ketuk atau tahan baris di bawah untuk menyusun", so learners find out that holding works too.

## Accessibility

- Screen readers keep using taps. Labels stay as they are now.
- Line numbers in the answer update after every drop.
- Under reduced motion, nothing animates (no bounce) except the line following the finger.

## Build notes (left to the builder)

- `LongPressDraggable<ParsonsLine>` with `delay: 300 ms`, and `DragTarget`s for the answer slots and the pool. No new package.
- The answer area keeps its minimum height when empty, so there is always somewhere to drop.

## Tests

- Drag a line from the pool to the top of a non-empty answer: the reported order changes.
- Drag a line inside the answer to reorder it.
- Drag a line from the answer to the pool: it is removed.
- A drop clears feedback and keeps hints (lesson screen).
- Locked: dragging does nothing.
- Tapping still solves the question with no drag (existing tests).

## Non-goals

- Dragging in `fill_blank`.
- Dragging in the pool to reorder it.
