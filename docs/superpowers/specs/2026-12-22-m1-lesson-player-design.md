# M1: content model, loader, lesson player

Date: 2026-12-22. Status: approved by the owner on 2026-12-22 (design as proposed in chat, plus the M4 note below).

## Intent and why

The owner wants to learn HTML in the app itself. M1 makes the first real lessons playable end to end, on phone and web, and remembers finished lessons on the device so the owner can learn day by day before accounts exist (M4).

## Goals

- Lessons live as JSON in `content/`, validated by Dart models that reject bad data (CLAUDE.md sections 7 and 4).
- 3 original lessons from HTML dasar, each passing the CLAUDE.md content checklist.
- A lesson player for `explain` and `multiple_choice` steps, ending in a summary screen.
- Finished lessons are stored on the device; Beranda shows real progress and lays a tile per finished lesson.

## Non-goals (later milestones)

- `parsons`, `fill_blank`, hints UI (M2). `code_edit` and sandbox (M3). Login, sync, merge of guest progress (M4). Streak, freeze, daily goal, "cukup untuk hari ini" (M5). Report button (M6).

## Anti-goals

- Showing a number that is not real: the streak stays hidden until M5 (no demo numbers once content exists).
- Losing a finished lesson when the app is closed.
- Grading by exact text (not relevant to multiple choice, but the models must not encourage it).

## Approaches

1. **Local progress from M1 with `shared_preferences`** (chosen by the owner): small official package, a list of finished lesson ids. Usable for real learning now.
2. **Progress in memory only until M4:** no new package, but every app start resets the floor; the owner cannot use it day to day.
3. **A local database (sqlite/drift):** heavier than a list of ids needs.

## M4 note (owner request)

The local store is a stopgap. When M4 lands it must be revisited:
- `lib/store/progress_store.dart` carries a `// M4:` comment naming what changes: guest progress is merged into Supabase `lesson_progress` on login, the store becomes the offline queue, and the stored key format may need migrating.
- PROGRESS.md lists this under "Catatan untuk M4".

## Decisions (owner delegated the how)

- **Routes:** `/lesson/:chapterId/:lessonId` and `/lesson/:chapterId/:lessonId/done`, so lesson ids keep their slash (`html-basics/01-what-is-html`). Unknown ids show the not-found screen.
- **Content files:** `content/path.json` (ordered chapter ids), `content/<chapter>/chapter.json` (title, description, mini project title, ordered lesson file names), `content/<chapter>/<NN-slug>.json` lessons. Chapters without lessons yet (CSS dasar, JavaScript dasar) are listed and shown as "Segera hadir".
- **Validation** (throws `FormatException` with the field path): required fields and types; `minutes` 3 to 5; `xp` > 0; `steps` non-empty; `hints` 1 to 3; choice ids unique; `answerId` is one of the choices; lesson `id` equals `<chapter>/<file name without .json>`; ids unique across the path. A test loads every file in `content/` from disk; malformed fixtures fail.
- **Markdown:** a small renderer for paragraphs, `**bold**` and `` `inline code` ``; the step's `code` field renders as a code block in the platform monospace face (the real code font is picked in M3). No markdown package (Flutter's official one is discontinued).
- **Player:** one step per screen. Top: close button and a flat step progress bar. Bottom: one full-width button, "Lanjut" for explain, "Cek jawaban" for a question (disabled until a choice is picked). Choices are selectable panels with radio semantics.
- **Feedback:** right shows "Benar!" and the button turns into "Lanjut". Wrong shows "Belum tepat, coba lagi." and the learner can pick again, unlimited. Feedback is text plus colour, never colour alone. Success and error colours are added now (the spec deferred them to "when answer feedback exists", which is M1), from the earth range, AA checked in both themes.
- **Close mid-lesson:** returns to Beranda without saving partial progress (a lesson is 3 to 5 minutes).
- **Finish:** the lesson is stored as finished before the summary shows. Summary: XP earned, "Pelajaran berikutnya" if one exists, "Balik ke beranda".
- **Beranda:** next lesson = first unfinished lesson in path order; current chapter floor has one tile per lesson in that chapter; top bar shows total XP from finished lessons, no streak. When every available lesson is finished, the panel says so instead of showing a button. A loading state shows while content loads; a friendly error shows if content fails to load.
- **State:** no state library. `ProgressStore` is a `ChangeNotifier`; content and store are loaded once in `main` and passed to `createRouter`.

## Content (3 lessons, HTML dasar)

1. `01-what-is-html`: what HTML is, a page as text the browser reads.
2. `02-tags-and-elements`: opening and closing tags, an element.
3. `03-headings-and-paragraphs`: `h1` and `p`.

Each: 3 minutes, 10 XP, explain and multiple choice alternating, 1 to 3 hints written now (shown in M2), casual Indonesian, original wording, examples checked to be valid HTML.

## Left to the builder

- Exact copy within the checklist, choice wording, colours for feedback within AA.
