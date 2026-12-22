# M2 Tap Exercises Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `parsons` and `fill_blank` exercises that are finished with taps alone, plus progressive hints (offered after the first wrong answer) on every question kind.

**Architecture:**
- `lib/logic/content.dart` gets a `sealed class Exercise extends LessonStep` with `id`, `prompt`, `hints` and `bool isCorrect(List<String> answer)`. `MultipleChoiceStep`, `ParsonsStep` and `FillBlankStep` extend it. Every answer is a `List<String>` (choice id, line ids, or blank fills).
- `lib/exercises/` holds one widget per kind. Each renders the tappable pieces and reports the current answer through `onChanged(List<String>? answer)` (null = not ready to check).
- `LessonScreen` owns the "Cek jawaban"/"Lanjut" button, the feedback and the hints for every kind.

**Tech Stack:** Flutter 3.50.3, `material_ui`, go_router, flutter_test. No new dependency.

**Spec:** `docs/superpowers/specs/2026-12-22-m2-tap-exercises-design.md`. Also `DESIGN.md`.

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Colours from `Palette` only; flat (no shadow, gradient, blur, elevation); radius 6 for panels; 4 px spacing module; touch targets at least 48; content max width 720.
- Every explicit `TextStyle` sets `fontFamily: 'Lexend'`, except code text, which is `monospace` (same as `CodeBlock`).
- Copy is casual Indonesian, no em dash. Feedback never by colour alone.
- Hints: no hint button until the first wrong answer on that question; each tap of "Minta petunjuk" reveals the next one; the button disappears when all are shown; hints reset on the next step; no XP change.
- Parsons pool and fill_blank token row are shuffled every time the step opens; a parsons shuffle equal to a solution is reshuffled.
- Before each commit: `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`.
- Branch `m2-tap-exercises`.

## Review Focus

1. **A parsons shuffle that lands on a correct order** (2 lines, one valid order): the learner must never start on the answer. Task 1 `shuffleUnsolved never returns a solved order`.
2. **Editing after a wrong check:** feedback clears, revealed hints stay. Task 4 `hints stay after editing the answer`.
3. **Long code on a 320 px phone at text scale 2:** no overflow; code scrolls sideways. Task 3 `no overflow at 320 wide, text scale 2`.
4. **One token for several blanks** (`h1` opening and closing). Task 3 `one token fills two blanks`.
5. **Moving to the next step:** answer, feedback and hints reset. Task 4 `next step resets hints`.

---

### Task 1: Exercise models, validation, checking and shuffle

**Files:**
- Modify: `lib/logic/content.dart`
- Create: `lib/logic/shuffle.dart`
- Test: `test/logic/content_test.dart`, `test/logic/shuffle_test.dart`

**Interfaces:**
- Produces:
  - `sealed class Exercise extends LessonStep { String get id; String get prompt; List<String> get hints; bool isCorrect(List<String> answer); }`
  - `MultipleChoiceStep extends Exercise` (unchanged fields); `isCorrect(a) => a.length == 1 && a.single == answerId`.
  - `class ParsonsLine { const ParsonsLine(this.id, this.code); final String id; final String code; }`
  - `ParsonsStep extends Exercise { List<ParsonsLine> lines; List<List<String>> solutions; }`; correct when the answer equals one solution exactly.
  - `FillBlankStep extends Exercise { String template; List<String> tokens; List<List<String>> accepted; int get blankCount; }`; blanks are `___`; correct when the answer equals one accepted fill.
  - `List<T> shuffleUnsolved<T>(List<T> items, Random random, bool Function(List<T>) isSolved)` in `lib/logic/shuffle.dart`: shuffles a copy; reshuffles while `isSolved` holds, at most 20 tries, then returns the items rotated by one.
  - JSON kinds `parsons` (`id`, `prompt`, `hints`, `lines[{id, code}]`, `solutions`) and `fill_blank` (`id`, `prompt`, `hints`, `template`, `tokens`, `accepted`).

- [ ] **Step 1: Write failing tests** in `content_test.dart`, one per rule, each asserting `throwsA(isA<FormatException>().having((e) => e.message, 'message', startsWith('steps[0].<field>')))`:
  - parsons: fewer than 2 lines (`lines`); duplicate line id (`lines`); empty `code` (`lines[0].code`); no solutions (`solutions`); empty solution, unknown id, id twice (`solutions[0]`); every ordering is a solution, e.g. 2 lines with solutions `[[a,b],[b,a]]` (`solutions`); hints 0 or 4 (`hints`).
  - fill_blank: template without `___` (`template`); fewer than 2 or duplicate tokens (`tokens`); no accepted (`accepted`); fill with wrong length or unknown token (`accepted[0]`).
  - `parsons accepts either listed order`: solutions `[[a,b,c],[b,a,c]]` → `isCorrect([a,b,c])` and `isCorrect([b,a,c])` true, `isCorrect([a,c,b])` false, `isCorrect([a,b,c,d])` false (d a distractor).
  - `fill_blank checks fills`: template `<___>Halo</___>`, accepted `[[h1,h1]]` → `blankCount == 2`, `isCorrect([h1,h1])` true, `isCorrect([h1,p])` false.
  - `multiple choice isCorrect`: `['y']` true, `['x']` false.
- [ ] **Step 2: Write failing tests** in `shuffle_test.dart`: `shuffleUnsolved never returns a solved order` (2 items, `isSolved` = equals `[a,b]`, seeds 0..49 → never `[a,b]`); `keeps every item` (5 items, sorted result equals sorted input); `gives up after 20 tries with a rotation` (`isSolved` always true → returns `[b,c,a]` for `[a,b,c]`).
- [ ] **Step 3: Run** `flutter test test/logic` → FAIL (undefined `ParsonsStep`, `shuffleUnsolved`).
- [ ] **Step 4: Implement** in `content.dart` (reuse `_str`, `_strings`, `_list`, `_map`, `_fail`; move the hints check into one shared helper) and `shuffle.dart`. "Every ordering is a solution" can only happen with no distractors: fail when every solution uses all `n` lines and the number of distinct solutions equals `n!`.
- [ ] **Step 5: Run** `flutter test` → all pass.
- [ ] **Step 6: Commit** `feat: parsons and fill_blank models with checking`.

### Task 2: Move multiple choice into `lib/exercises/`

**Files:**
- Create: `lib/exercises/multiple_choice_exercise.dart`, `lib/exercises/tap_piece.dart`
- Modify: `lib/screens/lesson_screen.dart`
- Test: existing `test/screens/lesson_screen_test.dart` (must stay green, unchanged)

**Interfaces:**
- Produces:
  - `MultipleChoiceExercise({required MultipleChoiceStep step, required bool locked, required ValueChanged<List<String>?> onChanged})`: today's `_ChoiceTile` list; reports `[choiceId]` on tap.
  - `TapPiece({required String text, required String semanticsLabel, required VoidCallback? onTap, bool selected = false, bool code = false})`: the M1 choice tile look (surface fill, radius 6, 2 px action border when selected, min 48, InkWell). `code: true` uses monospace 14. Used by Task 3 too.
- [ ] **Step 1: Move** `_ChoiceTile` into `TapPiece` and the choice list into `MultipleChoiceExercise`; `LessonScreen` keeps `List<String>? _answer`, `bool? _correct` and calls `step.isCorrect(_answer!)`. Selecting a choice clears `_correct` (as today).
- [ ] **Step 2: Run** `flutter test` → all pass with no test edits.
- [ ] **Step 3: Commit** `refactor: multiple choice as an exercise widget`.

### Task 3: Parsons and fill_blank widgets

**Files:**
- Create: `lib/exercises/parsons_exercise.dart`, `lib/exercises/fill_blank_exercise.dart`
- Test: `test/exercises/parsons_exercise_test.dart`, `test/exercises/fill_blank_exercise_test.dart`

**Interfaces:**
- Consumes: `ParsonsStep`, `FillBlankStep`, `shuffleUnsolved` (Task 1); `TapPiece` (Task 2).
- Produces:
  - `ParsonsExercise({required ParsonsStep step, required bool locked, required ValueChanged<List<String>?> onChanged, Random? random})`: pool shuffled once in `initState` with `shuffleUnsolved(lines, random ?? Random(), (o) => step.isCorrect(ids of o))`; answer area numbered 1..n; empty area text "Ketuk baris di bawah untuk menyusun"; tapping a pool line appends it; tapping an answer line returns it to its pool slot; reports the id list, or null when empty. Semantics labels: pool `"<code>, ketuk untuk memasukkan"`, answer `"Baris <n>: <code>, ketuk untuk mengembalikan"`.
  - `FillBlankExercise({required FillBlankStep step, required bool locked, required ValueChanged<List<String>?> onChanged, Random? random})`: template split on `___`, shown monospace on `tileEmpty` (CodeBlock look) inside a horizontal scroll, blanks as boxes at least 48 high; tokens shuffled once (`random.shuffle` of a copy) and not used up; a token tap fills the first empty blank; a filled-blank tap empties it; reports the fills when all are filled, else null. Labels: `"Kotak <n> kosong"`, `"Kotak <n>: <token>, ketuk untuk mengosongkan"`, token `"<token>, ketuk untuk mengisi"`.
  - Both: `locked: true` disables every tap.
- [ ] **Step 1: Write failing tests** (pump inside `MaterialApp(theme: buildTheme(Palette.light, Brightness.light), home: Scaffold(body: ...))`, `random: Random(1)`):
  - parsons `tap builds the answer in order`: tap `<p>` then `Halo` → last `onChanged` value `[a, b]`; `find.bySemanticsLabel('Baris 1: <p>, ketuk untuk mengembalikan')` found.
  - parsons `tap returns a line to the pool`: after the above, tap answer line 1 → value `[b]`; tap it again → `null` and the empty text shows.
  - parsons `starts on an unsolved order`: two-line step, seeds 0..19 → first pool order never equals the solution.
  - parsons `locked ignores taps`: `locked: true`, tap a line → `onChanged` never called.
  - fill `one token fills two blanks`: template `<___>Halo</___>`, tap `h1` twice → value `[h1, h1]`.
  - fill `tapping a filled blank empties it`: then tap `Kotak 1: h1, ketuk untuk mengosongkan` → value `null`; tap `p` → `[p, h1]`.
  - both `no overflow at 320 wide, text scale 2`: a line of 60 characters; `tester.takeException()` is null.
- [ ] **Step 2: Run** `flutter test test/exercises` → FAIL (widgets missing).
- [ ] **Step 3: Implement** both widgets.
- [ ] **Step 4: Run** `flutter test` → all pass.
- [ ] **Step 5: Commit** `feat: parsons and fill_blank exercise widgets`.

### Task 4: Lesson player runs every kind, with hints

**Files:**
- Modify: `lib/screens/lesson_screen.dart`, `test/support/fixtures.dart`
- Test: `test/screens/lesson_screen_test.dart`

**Interfaces:**
- Consumes: the three exercise widgets (Tasks 2, 3); `Exercise.isCorrect`, `Exercise.hints`.
- Produces: no new public API. State in `_LessonScreenState`: `List<String>? _answer`, `bool? _correct`, `bool _missedOnce`, `int _hintsShown`; all reset when `_index` changes. Each exercise is wrapped in `KeyedSubtree(key: ValueKey(_index))` so its own state resets.
- [ ] **Step 1: Extend fixtures:** add a lesson `a/03-three` "Pelajaran tiga" to chapter `a` with steps: parsons (lines a `<p>`, b `Halo`, c `</p>`, d `<h1>` distractor; solutions `[[a,b,c]]`; hints `['Mulai dari tag pembuka.', 'Tag penutup di akhir.']`), then fill_blank (template `<___>Halo</___>`, tokens `[h1, p]`, accepted `[[h1,h1],[p,p]]`, hints `['Pembuka dan penutup harus sama.']`). Fix any test that counted chapter `a` lessons (home "dari 2" becomes "dari 3").
- [ ] **Step 2: Write failing tests:**
  - `no hint button before a wrong answer`: on the question of `a/01-one`, `find.text('Minta petunjuk')` finds nothing.
  - `hint button appears after a wrong answer and reveals hints one by one`: in `a/03-three`, tap `<p>`, `</p>`, `Halo`, Cek → `Belum tepat, coba lagi.` and `Minta petunjuk`; tap it → `Petunjuk 1` and `Mulai dari tag pembuka.`; tap again → `Tag penutup di akhir.` and `Minta petunjuk` gone.
  - `hints stay after editing the answer`: after one hint, tap an answer line → feedback gone, `Mulai dari tag pembuka.` still shown.
  - `parsons then fill_blank reach the summary`: correct parsons, Lanjut, fill `p` `p`, Cek, `Benar!`, Lanjut → `Pelajaran selesai!`.
  - `next step resets hints`: wrong parsons, one hint, then correct, Lanjut → on fill_blank `Mulai dari tag pembuka.` and `Minta petunjuk` absent.
  - `Cek jawaban disabled until fill is complete`: on fill_blank with one blank filled, the FilledButton's `onPressed` is null.
- [ ] **Step 3: Run** `flutter test test/screens/lesson_screen_test.dart` → FAIL.
- [ ] **Step 4: Implement:** `switch (step)` picks the widget; button rules as M1 (`Cek jawaban` enabled when `_answer != null`; after correct, `Lanjut`). On a wrong check set `_missedOnce = true`. Under `_Feedback`, when `_missedOnce && _hintsShown < hints.length` and not correct, show `TextButton('Minta petunjuk')`. Revealed hints render as `Petunjuk N` (bodySmall, inkMuted) over the hint text (bodyMedium), 8 px apart, inside `Semantics(liveRegion: true)`.
- [ ] **Step 5: Run** `flutter test` → all pass.
- [ ] **Step 6: Commit** `feat: lesson player runs parsons and fill_blank with progressive hints`.

### Task 5: Real content and docs

**Files:**
- Modify: `content/html-basics/02-tags-and-elements.json`, `content/html-basics/03-headings-and-paragraphs.json`, `test/content/content_files_test.dart`, `PROGRESS.md`, `DECISIONS.md`, `DESIGN.md`

- [ ] **Step 1: Write failing test** `course has every exercise kind` in `content_files_test.dart`: across all lessons, steps include at least one `MultipleChoiceStep`, one `ParsonsStep`, one `FillBlankStep`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Add** a `fill_blank` to lesson 02 (complete a paragraph's opening and closing tag; accepted `[["p","p"]]`, one distractor token) and a `parsons` to lesson 03 (order a heading line and a paragraph's lines; include one distractor line; list both orders if the h1 and p can swap). Original Indonesian copy, 1 to 3 hints that do not reveal the answer, no em dash. Raise `minutes` to 4 if the lesson now has more than 6 steps.
- [ ] **Step 4: Run** `flutter test` → all pass.
- [ ] **Step 5: Docs:** DECISIONS.md M2 section (tap only, hints after the first wrong answer, shuffle on open, tokens not used up, `accepted` until the M3 sandbox). DESIGN.md: `TapPiece`, hint block. PROGRESS.md: M2 status, phone test steps, "Catatan untuk M3: isian kode pindah ke `checks` di sandbox".
- [ ] **Step 6: Commit** `feat: add parsons and fill_blank to the HTML lessons` and `docs: M2 decisions, design and progress`.

### Task 6: Verify on phone and web

- [ ] **Step 1:** On the phone (hot reload running), guarded taps only: lesson 02 fill_blank (one wrong fill, one hint, then right), lesson 03 parsons (wrong order, hint, distractor stays out, right order), summary. Dark and light; restore dark.
- [ ] **Step 2:** `flutter build web`, serve `build/web`, play the same in the browser at 390 and 1280 wide; console has no errors.
- [ ] **Step 3:** Fix anything found test-first; update PROGRESS.md with what was checked.
