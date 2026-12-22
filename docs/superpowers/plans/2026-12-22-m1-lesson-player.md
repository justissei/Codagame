# M1 Lesson Player Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make three original HTML lessons playable from Beranda to a summary screen, on phone and web. Finished lessons are remembered on the device.

**Architecture:**
- Pure Dart models in `lib/logic/content.dart` parse and validate the JSON under `content/`.
- A loader reads the files through an injectable `read` function: `rootBundle` in the app, `dart:io` in tests.
- `ProgressStore` (`ChangeNotifier` over `shared_preferences`) holds the finished lesson ids.
- `main` loads both once, showing a loading state and an error state, then builds the router with them.
- Screens read the course and the store from constructor arguments. There is no state library.

**Tech Stack:** Flutter 3.50.3, `material_ui`, go_router, flutter_test, and `shared_preferences` ^2.5.6 (new).

**Spec:** `docs/superpowers/specs/2026-12-22-m1-lesson-player-design.md`. Also read `DESIGN.md` for the visual rules.

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Colours come from `Palette` only. Flat fields: no shadow, gradient, blur or elevation. Radius is 6 for panels and 2 for tiles and bars. Spacing is on the 4 px module. Touch targets are at least 48. Content max width is 720.
- User-facing copy is casual Indonesian, with no em dash. Feedback is never shown by colour alone.
- Never show a number without real data: the streak stays hidden.
- Lesson ids are `<chapterId>/<NN-slug>`.
- Before each commit, `dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` must all pass.
- The work happens on branch `m1-lesson-player`.

## Review Focus

1. **Opening a lesson URL directly on web, then pressing close:** this should go to Beranda without a pop error. Covered by Task 5 `close without history goes home`.
2. **Finishing the last available lesson:** the summary has no "Pelajaran berikutnya", and Beranda shows the all-done panel. Covered by Task 5 `last lesson has no next button` and Task 6 `all done shows finished panel`.
3. **Restarting the app after finishing a lesson:** the lesson should still be finished. Covered by Task 3 `persists across store instances`.
4. **A content file with an unknown step kind, or an `answerId` not among the choices:** this should give a `FormatException` naming the field. Covered by Task 1.
5. **Double tap on the last "Lanjut":** the lesson should be stored once and the summary opened once. Covered by Task 5 `double tap finishes once`.

---

### Task 1: Content models and validation

**Files:**
- Create: `lib/logic/content.dart`
- Test: `test/logic/content_test.dart`

**Interfaces (produced):**
```dart
class Choice { final String id, text; }
sealed class Step {}
class ExplainStep extends Step { final String markdown; final String? code; }
class MultipleChoiceStep extends Step { final String id, prompt, answerId; final List<String> hints; final List<Choice> choices; }
class Lesson { final String id, title; final int minutes, xp; final List<Step> steps;
  factory Lesson.fromJson(Object? json, {required String expectedId}); }
class Chapter { final String id, title, description, miniProject; final List<Lesson> lessons;
  factory Chapter.fromJson(Object? json, {required String id, required List<Lesson> lessons}); }
class Course { final List<Chapter> chapters;
  List<Lesson> get lessons;                 // all, path order
  Lesson? lessonById(String id);
  Chapter chapterOf(Lesson lesson);
  Lesson? nextAfter(String lessonId); }      // next lesson in path order, or null
Future<Course> loadCourse(Future<String> Function(String path) read);
```

**JSON shapes:**
- `path.json`: `{"chapters": ["html-basics", "css-basics", "js-basics"]}`
- `<chapter>/chapter.json`: `{"title", "description", "miniProject", "lessons": ["01-what-is-html", ...]}`. The `lessons` list may be empty.
- Lesson: `{"id", "title", "minutes", "xp", "steps": [...]}`. Each step is either:
  - `{"kind":"explain","markdown", "code"?}`
  - `{"kind":"multiple_choice","id","prompt","hints":[...],"choices":[{"id","text"}],"answerId"}`

Every rule failure throws `FormatException('<path>: <problem>')`, where the path looks like `steps[2].answerId`.

- [ ] **Step 1: Write the failing tests.** Start from one valid lesson map helper `validLesson()`. Then:
  - `valid lesson parses`: 2 steps; types are `ExplainStep` and `MultipleChoiceStep`.
  - One `throwsFormatException` test each for:
    - `title` missing
    - `minutes: "3"` (wrong type)
    - `minutes: 6`
    - `xp: 0`
    - `steps: []`
    - `hints: []`
    - 4 hints
    - duplicate choice ids
    - `answerId` not among the choices
    - `kind: "parsons"`, which M1 does not support yet. Its message contains `steps[1].kind`.
    - `id` different from `expectedId`
  - `loadCourse reads path order`: use an in-memory `read` map with 2 chapters, the second having `lessons: []`. Check `lessons.length`, `nextAfter(first)`, `nextAfter(last) == null`, `chapterOf`, and `lessonById('x/y') == null`.
  - `duplicate lesson id across path throws`.

- [ ] **Step 2: Run it.** Run `flutter test test/logic/content_test.dart`. Expected: FAIL to load.

- [ ] **Step 3: Implement.** Use small private readers: `String _str(Map m, String key, String path)`, `int _int(...)` and `List<Object?> _list(...)`, which throw on missing keys or wrong types. `loadCourse` builds each lesson's `expectedId` as `'$chapterId/$fileName'` and reads `'content/$chapterId/$fileName.json'`.

- [ ] **Step 4: Run it.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: add validated content models and course loader`.

---

### Task 2: Lesson content and asset loading

**Files:**
- Create:
  - `content/path.json`
  - `content/html-basics/chapter.json`
  - `content/html-basics/01-what-is-html.json`, `02-tags-and-elements.json`, `03-headings-and-paragraphs.json`
  - `content/css-basics/chapter.json`, `content/js-basics/chapter.json` (with `lessons: []`)
- Modify: `pubspec.yaml`, which declares `content/`, `content/html-basics/`, `content/css-basics/` and `content/js-basics/` under `assets:`
- Test: `test/content/content_files_test.dart`
- Delete: `content/.gitkeep`

**Chapter data:**
- `html-basics`: "HTML dasar", mini project "Halaman profil".
- `css-basics`: "CSS dasar", mini project "Landing page".
- `js-basics`: "JavaScript dasar", mini project "To-do list".

**Lessons:** follow the spec's content section. Each lesson is 3 minutes and 10 XP, with explain and `multiple_choice` steps alternating, 2 to 3 questions per lesson, and 1 to 3 hints that do not give the answer away. The copy is original, casual Indonesian. Every HTML example must be valid.

- [ ] **Step 1: Write the failing test.**
  - `all content loads and validates`: `loadCourse((p) => File(p).readAsString())`. Expect 3 chapters, 3 lessons, and the first lesson id `html-basics/01-what-is-html`.
  - `no em dash in content`: every file under `content/` has no `—`.

- [ ] **Step 2: Run it.** Expected: FAIL, because the files are missing.

- [ ] **Step 3: Write the JSON files.** Update `pubspec.yaml` assets.

- [ ] **Step 4: Run it.** Expected: PASS. Then reread each lesson against the CLAUDE.md checklist: one concept, at most 5 minutes, correct examples, hints that do not leak the answer, casual and clear.

- [ ] **Step 5: Commit.** Message: `content: add first three HTML lessons`.

---

### Task 3: ProgressStore

**Files:**
- Create: `lib/store/progress_store.dart`
- Modify: `pubspec.yaml` (`flutter pub add shared_preferences`)
- Test: `test/store/progress_store_test.dart`

**Interfaces (produced):**
```dart
class ProgressStore extends ChangeNotifier {
  ProgressStore(SharedPreferences prefs);
  static Future<ProgressStore> load();          // SharedPreferences.getInstance()
  Set<String> get done;                          // unmodifiable
  bool isDone(String lessonId);
  Future<void> markDone(String lessonId);        // idempotent; notifies only on change
}
```
The key is `completed_lessons_v1` (a string list). The class doc carries the comment `// M4: guest progress here is merged into Supabase lesson_progress on login; this store becomes the offline queue; migrate the key if its format changes.`

- [ ] **Step 1: Write the failing tests.** Use `SharedPreferences.setMockInitialValues({})`:
  - `starts empty`.
  - `markDone stores and notifies once`: a listener counter; two calls with the same id leave the counter at 1.
  - `persists across store instances`: a new `ProgressStore(await SharedPreferences.getInstance())` sees the id.

- [ ] **Step 2: Run them.** Expected: FAIL.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run them.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: store finished lessons on the device`.

---

### Task 4: Feedback colours and markdown text

**Files:**
- Modify: `lib/theme/palette.dart` (adds `success`, `error`), `test/theme/contrast_test.dart`
- Create: `lib/widgets/markdown_text.dart`
- Test: `test/widgets/markdown_text_test.dart`

**Values:**

| field | light | dark |
|---|---|---|
| success | `#3D6B4A` | `#9CC9A7` |
| error | `#A23E2C` | `#EE9A85` |

Both are tested at ≥ 4.5 against `surface` and `ground` in each palette.

**Interfaces (produced):**
- `List<InlineSpan> parseInline(String text, {required TextStyle code})`, which handles `**bold**` and `` `code` ``. Unclosed markers stay literal.
- `class MarkdownText extends StatelessWidget { const MarkdownText(this.markdown); }`: paragraphs split on blank lines, 12 apart, in `bodyMedium`.
- `class CodeBlock extends StatelessWidget { const CodeBlock(this.code); }`: a `tileEmpty` field, radius 6, padding 12, `fontFamily: 'monospace'`, size 14, and horizontal scrolling for long lines.

- [ ] **Step 1: Write the failing tests.**
  - Contrast pairs for `success` and `error`.
  - `parseInline('a **b** `c`')`: 4 spans; `b` has w600; `c` uses the code style.
  - `parseInline('a **b')`: one span, `'a **b'`.
  - `MarkdownText('p1\n\np2')` shows 2 `Text.rich` widgets.

- [ ] **Step 2: Run them.** Expected: FAIL.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run them.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: add feedback colours and small markdown renderer`.

---

### Task 5: Lesson player and summary

**Files:**
- Create: `lib/screens/lesson_screen.dart`, `lib/screens/lesson_done_screen.dart`, `test/support/fixtures.dart`
- Modify: `lib/router.dart`, `test/router_test.dart`
- Test: `test/screens/lesson_screen_test.dart`

**Interfaces:**
- Consumes: `Course`, `Lesson`, `ProgressStore`, `MarkdownText`, `CodeBlock`, `Palette.success/error`, `Panel`.
- Produces:
  - `GoRouter createRouter({String initialLocation = '/', required Course course, required ProgressStore progress})`.
  - Routes: `/lesson/:chapterId/:lessonId` builds `LessonScreen(lesson, progress)`, and `.../done` builds `LessonDoneScreen(lesson, next: course.nextAfter(id))`. An unknown id builds `NotFoundScreen`.
  - `test/support/fixtures.dart`: `Course testCourse()` has 2 lessons in chapter `a` (`a/01-one`, `a/02-two`, each one explain step and one multiple-choice step with the answer `"y"`) plus an empty chapter `b`. `Future<ProgressStore> testStore([Set<String> done = const {}])`. `Future<void> pumpApp(WidgetTester t, String url, {Course? course, ProgressStore? progress, Size size = const Size(390, 844)})`.

**Behaviour:**
- The top row has a close `IconButton` (`Icons.close`, tooltip "Tutup"). It calls `context.canPop() ? context.pop() : context.go('/')`.
- Below it is a `LinearProgressIndicator` with value `(index + 1) / steps.length`, minHeight 4, radius 2, colour `tileSage` on `tileEmpty`.
- The body is scrollable:
  - An explain step shows `MarkdownText` plus a `CodeBlock` if it has code.
  - A question step shows the prompt (`titleMedium`), then the choices as `Panel`s at least 48 tall, inside `Semantics(inMutuallyExclusiveGroup: true, checked: selected)`. The selected choice gets a 2 px `action` border.
- Feedback line:
  - Right: "Benar!" in `success` with `Icons.check_circle_outline`.
  - Wrong: "Belum tepat, coba lagi." in `error` with `Icons.error_outline`.
  - Picking another choice clears a wrong state.
- The bottom button is full width:
  - On an explain step it says "Lanjut".
  - On an unanswered question it says "Cek jawaban" and stays disabled until a choice is picked.
  - After a right answer it says "Lanjut".
- On the last step, "Lanjut" sets a `_finishing` flag, awaits `progress.markDone(lesson.id)`, then calls `context.pushReplacement('/lesson/${lesson.id}/done')`.
- The summary is `headlineSmall` "Pelajaran selesai!" (header), the lesson title, and "+${lesson.xp} XP". It has a `FilledButton` "Pelajaran berikutnya" (only if `next != null`), which does `pushReplacement` to that lesson, and a `TextButton` "Balik ke beranda", which does `go('/')`.

- [ ] **Step 1: Write the failing tests.**
  - `test/screens/lesson_screen_test.dart`:
    - `explain then question flow`: "Cek jawaban" is disabled before a choice. A wrong choice shows "Belum tepat, coba lagi.". The right choice shows "Benar!". "Lanjut" reaches the summary with "+10 XP". The store has `a/01-one`.
    - `next lesson button opens lesson 2`.
    - `last lesson has no next button`.
    - `close without history goes home`: open `/lesson/a/01-one` directly, tap the "Tutup" tooltip, and "Lanjutkan pelajaran" or the home panel shows.
    - `double tap finishes once`: on the last step, `tester.tap` twice without a pump in between. Then the store `done.length` is 1 and one `LessonDoneScreen` exists.
    - `wrong answer feedback has icon and text`.
  - `test/router_test.dart`: switch to `pumpApp`. The lesson cases become `/lesson/a/01-one` (shows the lesson's first explain text) and `/lesson/a/nope` (shows not-found). Remove the old slash-id case and the `abc` cases.

- [ ] **Step 2: Run them.** Expected: FAIL.

- [ ] **Step 3: Implement the screens and routes.** `main.dart` keeps compiling in this task by passing placeholder values is not allowed. Instead, Task 6 owns `main`. Until then, `main.dart` builds the router inside its own temporary `FutureBuilder`. Do Task 6 Step 3's loader now if that is simpler, and ledger the choice.

- [ ] **Step 4: Run all tests.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: add lesson player and summary screen`.

---

### Task 6: Beranda from real progress, app startup states

**Files:**
- Modify: `lib/screens/home_screen.dart`, `lib/main.dart`, `test/screens/home_screen_test.dart`
- Delete: `lib/screens/home_demo_data.dart`
- Create: `lib/screens/home_logic.dart` (a pure helper)
- Test: `test/screens/home_logic_test.dart`, `test/app_startup_test.dart`

**Interfaces (produced):**
- `String chapterStatus(Chapter c, Set<String> done)` returns one of:
  - "Segera hadir" if there are no lessons
  - "Belum mulai" if none are done
  - "Selesai" if all are done
  - otherwise "$n dari $total selesai"
- `int totalXp(Course c, Set<String> done)`.
- `HomeScreen({required Course course, required ProgressStore progress})` listens to the store with `ListenableBuilder`.
- `CodagameApp({Future<(Course, ProgressStore)> Function()? load})` defaults to loading from `rootBundle.loadString` and `ProgressStore.load()`.

**Beranda behaviour:**
- `next` = the first lesson not done.
- The current chapter is `next`'s chapter, or the last chapter with lessons when everything is done.
- The top bar shows "Codagame" and "$xp XP" (no streak).
- The continue panel shows the next lesson's title and "<chapter> · Pelajaran N · M menit", where N is its 1-based position in the chapter. Its button pushes `/lesson/<id>`.
- When everything is done, the panel shows the title "Semua pelajaran yang ada sudah selesai" and the body "Pelajaran baru segera hadir." with no button.
- The floor uses the current chapter's lessons. The other chapters are rows with `chapterStatus`.

**Startup:**
- While loading, a `Scaffold` on `ground` with a centred `CircularProgressIndicator` (colour `action`) and the semantics label "Memuat pelajaran".
- On error, the header "Pelajaran gagal dimuat" and the body "Coba tutup lalu buka lagi aplikasinya." The error is logged with `debugPrint`.

- [ ] **Step 1: Write the failing tests.**
  - `chapterStatus`: all four cases.
  - `totalXp`: sum over the done lessons only.
  - Home, using `pumpApp` with `testCourse()`:
    - `fresh start points at first lesson`: shows the first lesson title, "0 XP" and "0 dari 2 selesai".
    - `after one lesson the floor advances`: with store `{a/01-one}`, shows the lesson 2 title, "10 XP" and "1 dari 2 selesai".
    - `all done shows finished panel`: shows no "Lanjutkan pelajaran".
    - `empty chapter shows Segera hadir`.
    - Keep the existing layout tests (320 at 1.3 scale, 720 cap, 360 floor, dark theme, button ≥ 48, back from lesson returns), now driven by the fixtures.
  - `test/app_startup_test.dart`:
    - `shows loading then home`: `load` completes from a `Completer`; the loading semantics show first, then Beranda.
    - `shows error when content fails`: `load` throws `FormatException`; "Pelajaran gagal dimuat" shows.

- [ ] **Step 2: Run them.** Expected: FAIL.

- [ ] **Step 3: Implement.** Delete the demo data file.

- [ ] **Step 4: Run all checks.** Expected: all pass.

- [ ] **Step 5: Commit.** Message: `feat: drive Beranda from content and stored progress`.

---

### Task 7: Verify, document

**Files:** Modify `DECISIONS.md`, `PROGRESS.md`, `DESIGN.md` (feedback colours, choice panel, step bar).

- [ ] **Step 1: Check on the phone.** Run `flutter run` on the phone with hot reload. Before every scripted tap, check that Codagame is the foreground app. Play lesson 1 fully, choosing a wrong answer once. Check the summary, then "Pelajaran berikutnya", close mid-lesson, and back. Restart the app and check that lesson 1 is still done. Do it in dark mode and light mode, then restore the owner's dark mode.

- [ ] **Step 2: Check on web.** Run `flutter build web`, serve it, and play lesson 1 at 390 wide. Open `/#/lesson/html-basics/02-tags-and-elements` directly and press close. Check the console for errors.

- [ ] **Step 3: Update the docs.**
  - DECISIONS: `shared_preferences` (why: the owner chose local progress in M1), the route shape, the markdown subset, the feedback colours, close without saving, and no streak shown.
  - PROGRESS: M1 status, how to try it, and a "Catatan untuk M4" section.
  - DESIGN: new components and colours.

- [ ] **Step 4: Run all checks and commit.** Message: `docs: M1 decisions, progress and design updates`.

- [ ] **Step 5: Report the antislop Delivery Gate.** Write a full report including the content copy rules (R-02, R-15, R-16, R-36, R-38), with the click-through evidence from Steps 1 and 2.
