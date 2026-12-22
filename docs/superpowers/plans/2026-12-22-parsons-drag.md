# Parsons Drag and Drop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lines in a parsons exercise can be held and dragged into place, reordered, or dragged back, while taps keep working. A landing line gives an experimental bounce.

**Architecture:** A pure function decides where a dropped line goes. `ParsonsExercise` wraps each piece in a `LongPressDraggable<ParsonsLine>`. Each answer piece and the pool are `DragTarget`s, and the drop point picks the slot. The bounce is a keyed `TweenAnimationBuilder` on the piece that just landed.

**Tech Stack:** Flutter 3.50 / Dart 3.14, `package:material_ui`, flutter_test. No new dependency.

**Spec:** docs/superpowers/specs/2026-12-22-parsons-drag-design.md

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `flutter/material.dart`. `package:flutter/services.dart` is allowed for haptics.
- Taps must still solve every exercise with no drag (CLAUDE.md M2 check). Existing tap tests must keep passing unchanged.
- Hold delay is 300 ms. The indicator is 2 px in `p.action`. The bounce scales 0.92 to 1 with `Curves.elasticOut` over 400 ms, and is off when `MediaQuery.disableAnimationsOf(context)` is true.
- User-facing text is Indonesian. The empty answer area reads `Ketuk atau tahan baris di bawah untuk menyusun`.
- Tap targets stay at least 48x48. Light and dark themes both work.
- Run `dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` before every commit.

## Review Focus

1. **Scrolling a long question:** a quick swipe over a line scrolls the page and picks nothing up. Task 2 `a short press does not start a drag`.
2. **Dropping a line on its own spot** or cancelling a drag: the order and the reported answer stay the same, and no feedback is cleared. Task 1 `same slot is a no-op`, Task 2 `drop outside changes nothing`.
3. **Dragging the last answer line back to the pool:** the empty-state text returns and the reported answer becomes null. Task 2 `drag the only answer line back to the pool`.
4. **Text scale 2 on a 320 px phone:** the raised copy of a line is no wider than the line, and there is no overflow during a drag. Task 3 `drag feedback keeps the piece width`.
5. **Reduced motion:** a landing line does not animate. Task 3 `no bounce under reduced motion`.

---

### Task 1: Slot logic

**Files:**
- Create: `lib/logic/parsons_order.dart`
- Test: `test/logic/parsons_order_test.dart`

**Interfaces:**
- Produces: `List<T> placeAt<T>(List<T> answer, T item, int slot)`. It returns a new list with `item` at `slot`. `slot` counts gaps in `answer` as it is now, so it runs from 0 to `answer.length`. If `item` is already in `answer`, it moves.

- [ ] **Step 1: Write the failing tests**

```dart
expect(placeAt(['a', 'b'], 'x', 0), ['x', 'a', 'b']);      // new, top
expect(placeAt(['a', 'b'], 'x', 2), ['a', 'b', 'x']);      // new, end
expect(placeAt(['a', 'b', 'c'], 'a', 3), ['b', 'c', 'a']); // move down to end
expect(placeAt(['a', 'b', 'c'], 'c', 0), ['c', 'a', 'b']); // move up to top
expect(placeAt(['a', 'b', 'c'], 'a', 2), ['b', 'a', 'c']); // move down one
// 'same slot is a no-op': both gaps next to an item leave the list unchanged
expect(placeAt(['a', 'b', 'c'], 'b', 1), ['a', 'b', 'c']);
expect(placeAt(['a', 'b', 'c'], 'b', 2), ['a', 'b', 'c']);
```

- [ ] **Step 2: Run `flutter test test/logic/parsons_order_test.dart`**. Expected: FAIL (file not found).
- [ ] **Step 3: Implement `placeAt`.** Remove the item if present. If its old index was before `slot`, subtract 1 from the slot. Then insert.
- [ ] **Step 4: Run the test.** Expected: PASS.
- [ ] **Step 5: Commit** `feat: slot logic for dropping parsons lines`.

### Task 2: Drag and drop in ParsonsExercise

**Files:**
- Modify: `lib/exercises/parsons_exercise.dart`
- Test: `test/exercises/parsons_exercise_test.dart`

**Interfaces:**
- Consumes: `placeAt` (Task 1).
- Produces: nothing new for other files. `onChanged` still reports the ids or null.

- [ ] **Step 1: Write the failing widget tests.** Add a helper `holdAndDrag(tester, Finder from, Offset to)`. It starts a gesture at the centre of `from`, waits 400 ms (`pump(Duration(milliseconds: 400))`), moves to `to` in a few steps with a pump between, then releases and settles. Tests:
  - `drag a pool line to the top of the answer`: tap `<p>` in, then hold-drag `Halo` to the upper half of answer line 1. `calls.last == ['b', 'a']`. Ids follow the test file's fixture: `<p>`=a, `Halo`=b.
  - `drag inside the answer reorders`: tap `<p>`, then tap `Halo`, then drag line 2 to the upper half of line 1. The answer becomes `['b','a']`.
  - `drag the only answer line back to the pool`: tap `<p>` in, then drag it onto the pool area. `calls.last` is null and `Ketuk atau tahan baris di bawah untuk menyusun` shows.
  - `drop outside changes nothing`: tap `<p>` in, then drag it to the prompt area above the answer box. `calls` does not grow.
  - `a short press does not start a drag`: press `Halo`, move 200 px down after 100 ms, release. No new call, and `Halo` is still in the pool.
  - `locked lines cannot be dragged`: with `locked: true`, hold-drag a pool line to the answer. `calls` is empty.
  - Update the existing empty-state expectation to the new text.
- [ ] **Step 2: Run the parsons tests.** Expected: the new tests FAIL. The old tap tests still pass, apart from the text change.
- [ ] **Step 3: Implement.**
  - Wrap each piece in `LongPressDraggable<ParsonsLine>` with `data: line`, `delay: 300 ms`, `dragAnchorStrategy: pointerDragAnchorStrategy`, `maxSimultaneousDrags: locked ? 0 : 1`, `childWhenDragging` set to the piece at opacity 0.4, and `onDragStarted: HapticFeedback.selectionClick`. The `feedback` is a plain look-alike of the piece; Task 3 refines it.
  - Make each answer piece a `DragTarget<ParsonsLine>`. On drop, use the piece's `RenderBox` to turn the pointer into local space. The upper half means slot `i`, the lower half slot `i + 1`. Apply `placeAt` through `_set`.
  - Make the whole answer box a `DragTarget` too. A drop on its padding or the empty box means slot `answer.length`.
  - Make the pool `Wrap` (padded so it is never 0 tall) a `DragTarget` that removes the line from the answer.
  - Change the empty text to the new copy.
- [ ] **Step 4: Run the parsons tests, then all tests.** Expected: PASS.
- [ ] **Step 5: Commit** `feat: drag parsons lines into place, tap still works`.

### Task 3: Indicator, raised copy and bounce

**Files:**
- Modify: `lib/exercises/parsons_exercise.dart`
- Test: `test/exercises/parsons_exercise_test.dart`

**Interfaces:**
- Consumes: Task 2's targets. Keep the hovered slot in state as `int? _hoverSlot`. Set it in `onMove`, and clear it on leave or drop.

- [ ] **Step 1: Write the failing tests.**
  - `indicator marks the slot while dragging`: hold `Halo` and move it over the upper half of line 1 without releasing. `find.byKey(const ValueKey('parsons-slot-0'))` finds one widget. After release, it finds nothing.
  - `drag feedback keeps the piece width`: at 320 px wide with text scale 2, hold a pool line. The raised copy (`find.byKey(const ValueKey('parsons-drag-feedback'))`) is no wider than the source piece, and `tester.takeException()` is null.
  - `bounce plays when a line lands`: tap `<p>` in, then `pump(Duration(milliseconds: 50))`. A `Transform` scale under answer line 1 is below 1. After `pumpAndSettle` it is 1.
  - `no bounce under reduced motion`: wrap the pump in `MediaQueryData(disableAnimations: true)`, tap `<p>` in, then `pump()`. `tester.hasRunningAnimations` is false.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement.**
  - The indicator is a 2 px `p.action` bar keyed `parsons-slot-$slot`, drawn in the 8 px gap above slot `i`, or below the last line for the end slot.
  - The raised copy is `Material(elevation: 4)` holding the same `TapPiece` look. Its width comes from a `LayoutBuilder` around the source piece, and it is keyed `parsons-drag-feedback`.
  - For the bounce, remember the id that last landed (`_landed`). The piece with that id is wrapped in a `TweenAnimationBuilder<double>` keyed by a counter, with tween 0.92 to 1, `Curves.elasticOut`, and 400 ms (`Duration.zero` when animations are disabled). Its child is a `Transform.scale`.
- [ ] **Step 4: Run all tests.** Expected: PASS.
- [ ] **Step 5: Commit** `feat: drop indicator and an experimental landing bounce`.

### Task 4: Lesson screen check, docs, phone

**Files:**
- Test: `test/screens/lesson_screen_test.dart`
- Modify: `DECISIONS.md`, `DESIGN.md`, `PROGRESS.md`

- [ ] **Step 1: Write the test** `a drop clears feedback and keeps hints`. On `/lesson/a/03-three`, arrange a wrong order, then tap `Minta petunjuk`. Hold-drag answer line 3 to the top of line 1. `Belum tepat, coba lagi.` disappears and `Petunjuk 1` stays. Copy the helper from Task 2 into this file.
- [ ] **Step 2: Run it.** Expected: PASS (`onChanged` already clears feedback). If it fails, fix the cause in the lesson screen.
- [ ] **Step 3: Docs.**
  - DECISIONS M2 gets one line each for: drag plus tap, the 300 ms hold, and the experimental bounce.
  - DESIGN gets the drag states: raised copy, faded source, 2 px indicator, bounce.
  - PROGRESS: M2 marked merged, 120+ tests, `m2-polish` contents, and how to try drag on the phone. Remove the stale merge question.
- [ ] **Step 4: Phone check with hot reload, dark and light.** Hold-drag in, reorder, drag back, quick swipe scrolls, judge the bounce.
- [ ] **Step 5: Commit** `docs: drag and drop decisions and progress`.
