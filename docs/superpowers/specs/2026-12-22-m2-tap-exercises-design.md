# M2: susun baris, isi bagian kosong, petunjuk bertahap

## Intent

The player only knows explanations and multiple choice. M2 adds two exercise kinds that are done with taps alone (no typing, no dragging) and shows the hints that each question already carries. The owner stalled on HTML for two years out of boredom: more varied exercises fight the boredom, and hints give a way out when stuck without handing over the answer.

CLAUDE.md M2 done check: every exercise can be finished with taps alone on a phone; an alternative correct order is accepted.

## Goals

- `parsons` (susun baris): lines of code shown in a scrambled order; the learner taps them into an order. Any of the listed correct orders passes. Lines that belong to no correct order are distractors.
- `fill_blank` (isi bagian kosong): a code template with blanks; the learner taps tokens to fill them. Checked against a list of accepted fills.
- Progressive hints on every question kind, multiple choice included.
- One parsons and one fill_blank added to the existing HTML lessons, so both can be tried on the phone now.

## Non-goals

- Dragging. Tap only (decided with the owner: drag misses easily on a small screen).
- Running code. CLAUDE.md wants code fills checked by running them in the sandbox; the sandbox is M3. In M2 fill_blank compares against `accepted` only. M3 adds run-based `checks` for code fills.
- Report-error button (M6), `code_edit` (M3), more lessons (M7).

## Anti-goals

- A hint that gives the answer away.
- Any exercise that needs the keyboard or a drag to finish.
- Losing XP or being punished for using a hint (CLAUDE.md rule 5: hints are free).

## Hints (owner's choice: B)

- No hint button until the first wrong answer on that question.
- After a wrong answer, a "Minta petunjuk" text button appears under the feedback. Each tap reveals the next hint; revealed hints stack in order ("Petunjuk 1", "Petunjuk 2", ...). The button disappears once all hints are shown.
- Revealed hints stay visible while the learner changes the answer, and reset on the next step. Free, no XP change.

## Parsons on screen

```
Susun jadi paragraf yang benar:
┌──────────────────────────┐
│ 1  <p>                   │  ← jawabanmu (ketuk untuk balikin)
│ 2  Aku belajar HTML.     │
└──────────────────────────┘
 [ </p> ]  [ <h1> ]           ← baris tersisa (ketuk untuk masukin)
            [ Cek jawaban ]
```

- Every time the step opens, the pool is shuffled (owner's choice). A shuffle that already equals a correct order is reshuffled. The shuffle source is injectable so tests are deterministic.
- Tap a line in the pool: it is appended to the answer. Tap a line in the answer: it goes back to the pool (in its original pool position).
- Empty answer area shows "Ketuk baris di bawah untuk menyusun".
- "Cek jawaban" is enabled once the answer has at least one line. Correct means the answer list equals one of `solutions` exactly. A wrong answer keeps the arrangement so it can be adjusted; changing it clears the feedback (same as multiple choice). Locked after a correct answer.

## Fill blank on screen

```
<___>Halo, dunia!</___>
 [ h1 ]  [ p ]  [ title ]
```

- The template is shown like the code block, with each blank as a tappable box.
- The token row is shuffled every time the step opens, like the parsons pool.
- Tapping a token fills the first empty blank. Tokens are not used up (one token can fill several blanks). Tapping a filled blank empties it.
- "Cek jawaban" is enabled when every blank is filled. Correct means the fill list equals one of `accepted`. Wrong keeps the fills; changes clear the feedback; locked after correct.

## Content schema

```json
{ "kind": "parsons", "id": "...", "prompt": "...", "hints": ["..."],
  "lines": [{ "id": "a", "code": "<p>" }, ...],
  "solutions": [["a", "b", "c"]] }

{ "kind": "fill_blank", "id": "...", "prompt": "...", "hints": ["..."],
  "template": "<___>Halo, dunia!</___>",
  "tokens": ["h1", "p", "title"],
  "accepted": [["h1", "h1"]] }
```

Validation (FormatException with the field path, as M1):
- Both: `id`, `prompt` non-empty; `hints` 1 to 3.
- parsons: at least 2 lines, unique ids, non-empty `code`; at least 1 solution; each solution non-empty, only known ids, no id twice; not every ordering of the lines may be a solution (so a wrong starting order always exists).
- fill_blank: blanks are `___` in `template`, at least 1; tokens at least 2, unique; at least 1 accepted fill; each fill has one entry per blank and only uses tokens.

## Approach (owner picked 1)

1. **Chosen.** One widget per kind in `lib/exercises/` that renders the tappable pieces and reports the current answer to the lesson player. The player keeps the "Cek jawaban" button, the feedback and the hints for every kind. Checking is a pure function per step type in `lib/logic/`, tested. Hints and feedback are written once; matches the CLAUDE.md structure.
2. Each kind owns its check button, feedback and hints. Rejected: three copies of the hint and feedback logic that drift.
3. One "slots + tokens" engine for both. Rejected: parsons has several correct orders and line layout, fill_blank is inline in code; forcing them together is awkward and gets worse in M3.

## Constraints

- No new library. Lexend, Palette and the M1 components (FilledButton, TextButton, `_Feedback`, CodeBlock style) are reused.
- Touch targets at least 48 dp; every tappable piece has a semantics label ("Baris 2: Aku belajar HTML., ketuk untuk mengembalikan", "Kotak 1 kosong", "Kotak 1: h1, ketuk untuk mengosongkan").
- Code text is monospace. Long lines wrap between words so every piece and blank stays on screen (changed during the phone check: sideways scrolling hid the second blank). A token with no spaces can still break mid-word.
- Copy follows antislop: no em dash, Indonesian santai.
- Lessons stay 3 to 5 minutes; adjust `minutes` if a lesson grows.

## Left to the builder

- The exact shape of the exercise/player contract (e.g. a shared `Exercise` interface with `id`, `prompt`, `hints`, plus an `onChanged(answer)` callback).
- Which lessons get the new questions and their wording, following the CLAUDE.md content checklist.
- A PROGRESS.md "Catatan untuk M3" line: fill_blank code fills move to sandbox `checks`.
