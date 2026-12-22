# M4 Accounts and Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Email-code sign-in, and lesson progress that follows the account across devices without losing guest or offline progress.

**Architecture:** `ProgressStore` stays the single source for the UI and becomes the offline queue. `AccountSync` moves rows between it and a `Backend` interface; `SupabaseBackend` is the only file that imports the library. Row Level Security on the server is the only access control.

**Tech Stack:** Flutter 3.50 / Dart 3.14, `supabase_flutter` ^2.18.6, Postgres 17 on Supabase project `wsdgqshpumagmjohdniu`.

**Spec:** `docs/superpowers/specs/2026-12-23-m4-accounts-sync-design.md`

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `flutter/material.dart`.
- UI text in casual Indonesian, code and commits in English. Colours only from `Palette`. Touch targets at least 48 dp, content at most 720 wide.
- UI tasks use ui-ux-pro-max, antislop (mode during) and humanizer. Code tasks use ponytail.
- Never touch Supabase project `atpcvhfpvpkqttxbhfji` (the owner's shop).
- Never read, print or store a secret key, database password or SMTP password. `.env` is never committed.
- Without both env values the app behaves exactly as before M4.
- Before each commit: format, analyze and all tests are clean.

## Review Focus

1. A lesson is finished while a sync is running: it must not be marked as sent. (Task 3)
2. Sign-out or an account switch while a sync is running: the old account's rows must not land in the new state. (Task 3)
3. Android closes the app while the learner looks up the code: reopening `/auth` still offers the code field. (Task 5)
4. The code is pasted with spaces, or the email has capitals or a trailing space: it still works. (Task 5)
5. Supabase is unreachable or paused at app start: Beranda opens at normal speed and lessons work. (Task 4)

---

### Task 1: Tables and Row Level Security

**Files:** Create `supabase/migrations/<version>_accounts_and_progress.sql`, `supabase/tests/rls.sql`. Remove the `.gitkeep` in both folders.

**Interfaces:** Produces tables `public.profiles` and `public.lesson_progress` as in the spec, "Data".

- [ ] **Step 1:** Write `rls.sql`: `begin;`, two rows in `auth.users` (A, B), then blocks that set `role authenticated` and `request.jwt.claims`, each raising an exception when wrong, then `rollback;`. Cases:
  - A inserts own profile and own progress: allowed.
  - A selects progress: sees own rows only, 0 of B's.
  - A inserts progress or a profile with B's id: error 42501.
  - A updates B's profile: 0 rows. A changes own profile `id` to B's: error 42501.
  - A updates or deletes any progress row: error 42501.
  - `anon` selects or inserts in either table: error 42501.
  - `lesson_id` `'x'`, `xp` 1001, `daily_goal_lessons` 0: error 23514.
  - Same lesson twice with `on conflict do nothing`: one row, first `completed_at` kept.
- [ ] **Step 2:** Run it on project `wsdgqshpumagmjohdniu`. Expected: fails, relation does not exist.
- [ ] **Step 3:** Write the migration: tables, checks, `enable row level security`, `revoke all ... from anon, authenticated`, explicit grants, policies with both `using` and `with check` for update. Apply it as a migration and name the file after the recorded version.
- [ ] **Step 4:** Run `rls.sql` again. Expected: no error, and both tables have 0 rows afterwards. Run the Supabase security advisor. Expected: no finding for these tables.
- [ ] **Step 5:** Commit `feat: accounts and progress tables with row level security`.

### Task 2: Progress file with finish time, sent flag and owner

**Files:** Modify `lib/store/progress_store.dart`, `test/store/progress_store_test.dart`.

**Interfaces, produces:**

```dart
typedef LessonRecord = ({String lessonId, DateTime completedAt});

class ProgressStore extends ChangeNotifier {
  static Future<ProgressStore> load({DateTime Function() now = DateTime.now});
  Set<String> get done;
  bool isDone(String lessonId);
  String? get owner;                       // null for a guest
  List<LessonRecord> get unsent;
  Future<void> markDone(String lessonId);
  Future<void> adopt(String userId);       // guest: keep all; other owner: replace
  Future<void> markSent(Iterable<String> lessonIds);
  Future<void> mergeRemote(List<LessonRecord> rows);
  Future<void> clear();                    // back to an empty guest
}
```

Stored under `progress_v2` as `{"owner": null, "lessons": {"a/01": {"at": "<UTC ISO 8601>", "sent": false}}}`.

- [ ] **Step 1:** Tests, next to the three existing ones:
  - v1 ids are converted with `at` = now, unsent, and v1 is removed after v2 is written.
  - after a restart, `at`, `sent` and `owner` are the same.
  - `adopt('A')` as guest keeps lessons and leaves them unsent. `adopt('A')` twice changes nothing. `adopt('B')` over A leaves `done` empty.
  - `mergeRemote` adds missing lessons as sent, keeps local `at`, and never removes a local lesson.
  - `clear()` empties, sets owner to null, and a restart does not bring v1 back.
  - invalid JSON, a wrong type and a bad date each start empty and leave the raw text under `progress_v2_bad`.
  - listeners fire once per real change and not when nothing changed.
- [ ] **Step 2:** Run. Expected: the new tests fail.
- [ ] **Step 3:** Implement. Validate with a strict `fromJson`, as in `content.dart`.
- [ ] **Step 4:** Run all tests, commit `feat: progress keeps finish time, sent state and owner`.

### Task 3: Backend interface and sync

**Files:** Create `lib/supabase/backend.dart`, `lib/logic/sync.dart`, `test/logic/sync_test.dart`, `test/support/fake_backend.dart`.

**Interfaces, produces:**

```dart
enum BackendError { offline, wrongCode, tooMany, other }
class BackendException implements Exception { final BackendError error; }

abstract interface class Backend {
  String? get userId;
  String? get email;
  Stream<void> get authChanges;
  Future<void> sendCode(String email);
  Future<void> verifyCode(String email, String code);
  Future<void> signOut();                  // this device only, works offline
  Future<void> saveProgress(String userId, List<LessonRecord> rows, int Function(String lessonId) xpOf);
  Future<List<LessonRecord>> fetchProgress(String userId);
}

class AccountSync extends ChangeNotifier {
  AccountSync(ProgressStore progress, {Backend? backend, required int Function(String) xpOf});
  bool get available;                      // a backend is configured
  bool get signedIn;                       // available and progress.owner != null
  bool get sessionEnded;                   // signedIn but backend.userId != owner
  String? get email;
  bool get failed;                         // the last sync failed
  int get unsent;
  Future<void> sync();                     // never throws
  Future<void> sendCode(String email);
  Future<bool> verifyCode(String email, String code, {required Future<bool> Function(int unsent) confirmDiscard});
  Future<bool> signOut({bool discardUnsent = false}); // false: unsent work remains, still signed in
}
```

- [ ] **Step 1:** Tests with `FakeBackend` (in-memory rows per user, a switch for offline, `Completer`s to pause a call):
  - guest with 2 lessons signs in to an account that has 1 other: device and server both end with 3.
  - offline: the lesson stays unsent and `failed` is true; the next `sync()` online sends it and `failed` is false.
  - Review Focus 1: a lesson finished during `saveProgress` is still unsent afterwards and goes out in one follow-up run.
  - Review Focus 2: sign-out during `fetchProgress` leaves the store an empty guest.
  - two `sync()` calls at once never run in parallel.
  - `signOut()` with unsent work: sends and returns true online; returns false offline and keeps everything; with `discardUnsent` clears.
  - account B signs in over A's unsent work: asks with the right count; "no" signs B out and keeps A's progress; "yes" replaces it. Nothing unsent: does not ask.
  - session ends by itself: `sessionEnded` is true, `signedIn` stays true, `done` is unchanged.
  - no backend: `available` and `signedIn` are false and `sync()` does nothing.
- [ ] **Step 2:** Run. Expected: fail. **Step 3:** Implement; after every await, continue only if `progress.owner` is still the user the run started with.
- [ ] **Step 4:** Run all tests, commit `feat: sync progress between device and account`.

### Task 4: Supabase client and app start

**Files:** Create `lib/supabase/supabase_backend.dart`, `test/supabase/supabase_backend_test.dart`. Modify `pubspec.yaml`, `lib/main.dart`, `lib/router.dart`, `test/support/fixtures.dart`, `android/app/src/main/AndroidManifest.xml`, `.env.example`, `README.md`, `DECISIONS.md`. Create the local `.env` (ignored by git).

**Interfaces:** Consumes `Backend`, `AccountSync`. Produces `Future<Backend?> connectBackend()` (null without env values) and `createRouter(..., required AccountSync account)`.

- [ ] **Step 1:** Tests: `BackendException` mapping from library errors (`otp_expired` to `wrongCode`; status 429 to `tooMany`; socket or retryable fetch error to `offline`; the rest to `other`); a fetched row with a missing field, wrong type or bad date is rejected; `connectBackend()` without env values returns null; the app starts and shows Beranda when connecting throws or never finishes (Review Focus 5).
- [ ] **Step 2:** Run, expect failures. Add `supabase_flutter: ^2.18.6` and note the reason in `DECISIONS.md`.
- [ ] **Step 3:** Implement. `Supabase.initialize` with `publishableKey`, `detectSessionInUri: false`. Upserts use `ignoreDuplicates: true` (`profiles` first, then `lesson_progress`). `signOut` uses the local scope and swallows network errors. Every request has a 15 second limit. Start waits at most 3 seconds for the client, then goes on; the first sync is not awaited. Sync on resume through `AppLifecycleListener`, and after a finished lesson.
- [ ] **Step 4:** Add `INTERNET` to the main manifest. `.env.example` gets `SUPABASE_PUBLISHABLE_KEY` instead of `SUPABASE_ANON_KEY`. README: every `flutter run` and build command gets `--dart-define-from-file=.env`, plus how to make `.env`.
- [ ] **Step 5:** Run all tests and `flutter build web --dart-define-from-file=.env`. Commit `feat: connect the app to Supabase`.

### Task 5: Sign-in screen

**Files:** Create `lib/screens/auth_screen.dart`, `test/screens/auth_screen_test.dart`. Modify `lib/router.dart`, `test/router_test.dart`, `DESIGN.md`.

**Interfaces:** Consumes `AccountSync`. Route `/auth?next=<path>`; after signing in goes to `next` when it starts with `/lesson/`, else back, else `/settings`.

- [ ] **Step 1:** Widget tests:
  - email is trimmed and lower-cased; an invalid one shows "Emailnya belum lengkap" and sends nothing.
  - after sending, the code field has focus and the address is shown; "Kirim ulang" is off for 60 seconds.
  - `12 34 56` signs in as `123456`; the field accepts 6 to 10 digits, uses the number keyboard and `AutofillHints.oneTimeCode`.
  - each `BackendError` shows its own text next to the field and keeps what was typed: `wrongCode` "Kodenya salah atau sudah kedaluwarsa", `offline` "Nggak ada internet. Coba lagi nanti", `tooMany` "Terlalu sering minta kode. Tunggu sebentar ya", `other` "Ada yang salah. Coba lagi".
  - buttons are off and show progress while waiting; a double tap sends once.
  - Review Focus 3: rebuilt within the hour with a remembered address, the code step shows; after an hour or after "Ganti email", the email step shows.
  - already signed in: `/auth` goes to `/settings`. `next=https://x` is ignored.
  - labels are read by screen readers, no overflow at 320 px and 1.5x text, usable by keyboard.
- [ ] **Step 2:** Run, expect failures. **Step 3:** Implement. **Step 4:** Run all tests, commit `feat: sign in with an email code`.

### Task 6: Settings account panel

**Files:** Create `lib/screens/settings_screen.dart`, `test/screens/settings_screen_test.dart`, `lib/widgets/unsent_dialog.dart`. Modify `lib/router.dart`, `lib/screens/auth_screen.dart`, `test/router_test.dart`.

**Interfaces, produces:** `Future<bool> confirmDiscardUnsent(BuildContext context, int unsent)`, used by "Keluar" and by `verifyCode`.

- [ ] **Step 1:** Widget tests: guest sees "Masuk"; signed in shows email and "Semua progres tersimpan", or "N pelajaran belum terkirim" when some are waiting; `sessionEnded` shows "Sesimu habis" with "Masuk lagi"; "Keluar" online signs out; offline it opens the dialog, "Batal" keeps everything, "Tetap keluar" clears; without a backend the panel is absent and the title stays.
- [ ] **Step 2:** Run, expect failures. **Step 3:** Implement. **Step 4:** Run all tests, commit `feat: account panel in settings`.

### Task 7: Where signing in is offered

**Files:** Create `lib/logic/access.dart`, `test/logic/access_test.dart`. Modify `lib/router.dart`, `lib/screens/home_screen.dart`, `lib/screens/lesson_done_screen.dart`, and their tests.

**Interfaces, produces:** `bool needsLogin(Course course, String lessonId, AccountSync account)`: true only when `available`, not `signedIn`, and the lesson is outside the first chapter.

- [ ] **Step 1:** Tests: the four combinations of `needsLogin`; a guest opening `/lesson/b/01-x` (and its `/done`) lands on `/auth` and returns to the lesson after signing in; Beranda shows "Masuk untuk lanjut" when the next lesson is locked; "Pelajaran selesai" shows the sign-in line only for a guest with a backend; its next button leads to `/auth` when the next lesson is locked.
- [ ] **Step 2:** Run, expect failures. **Step 3:** Implement with go_router `redirect` and `refreshListenable: account`. **Step 4:** Run all tests, commit `feat: offer sign-in where it helps`.

### Task 8: Real checks and docs

- [ ] **Step 1:** Over the public API with the publishable key: create two confirmed test users by SQL, sign both in, and check that A gets 0 of B's rows and is refused when writing as B, and that no key-only request reads anything.
- [ ] **Step 2:** Emulator and web build, signed in as a test user whose code is set by SQL: finish a lesson on Android, reload the web, see it finished. Then airplane mode, finish another, come back online, see it on the web. Light, dark, 1.5x text. Then delete both test users by their exact ids and confirm none of their rows remain.
- [ ] **Step 3:** With the owner: a real code by email on their phone, for a new address and again for the same address (Supabase uses a different template for each).
- [ ] **Step 4:** Update `PROGRESS.md`, `DECISIONS.md`, `DESIGN.md`. Whole-branch review by an Opus subagent, fixes, antislop report. Commit `docs: M4 progress and decisions`.
