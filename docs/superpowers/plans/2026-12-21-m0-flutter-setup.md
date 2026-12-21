# M0 Flutter Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Flutter app (Android + web) with go_router placeholder screens for every route in CLAUDE.md section 11, strict analysis, formatting, tests, and docs to run it from Linux.

**Architecture:** One `GoRouter` built by `createRouter()` in `lib/router.dart`; every route renders a shared `PlaceholderScreen` (title only, no styling: the UI style is decided later in M0b). Unknown routes render `NotFoundScreen`. Tests pump the router at a given URL and look for the title.

**Tech Stack:** Flutter stable (latest at install), Dart, go_router, flutter_test, flutter_lints.

**Spec:** `docs/superpowers/specs/2026-12-21-flutter-stack-design.md` and `CLAUDE.md` (sections 3, 4, 11, 12, 13 M0, 15).

## Global Constraints

- User-visible text in casual Indonesian; code, file names, identifiers, commit messages in English.
- File names `snake_case.dart`, classes `PascalCase`. Empty folders get `.gitkeep`.
- Platforms: `android` and `web` only (no `ios/` folder in MVP).
- Before each commit: `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test` all pass.
- No new library without a reason in `DECISIONS.md`. M0 adds only `go_router`.
- No `sudo` from Claude: anything needing it is a command handed to the owner.
- Branch `m0-setup`; no push to `main`, no force push.

## Review Focus

- **Lesson id with a slash** (`/lesson/html-basics/01-what-is-html`, the id format from CLAUDE.md section 7): must not crash; in M0 it shows the not-found screen. Pinned in Task 2; the real fix is an M1 decision.
- **Unknown URL** (`/abc`): shows "Halaman nggak ketemu" and a working "Balik ke beranda". Pinned in Task 2.
- **Android back button on the home screen**: exits the app instead of looping; go_router default, checked by hand in Task 3.
- **Web refresh on a deep URL**: Flutter web uses hash URLs (`/#/path`) by default, so refresh works on any static host. Kept for M0; revisit in M8 if path URLs are wanted (needs a Vercel rewrite).
- **Toolchain drift**: `flutter doctor` must be clean for Android and Chrome before Task 2, otherwise build errors look like code bugs.

---

### Task 1: Toolchain on the laptop

**Files:** none in the repo (user environment only).

- [ ] **Step 1: Owner installs Java.** Hand the owner: `sudo pacman -S --needed jdk17-openjdk`. Wait for confirmation.
- [ ] **Step 2: Install Flutter.** `git clone -b stable --depth 1 https://github.com/flutter/flutter.git ~/development/flutter`
- [ ] **Step 3: Install Android command-line tools** into `~/Android/Sdk/cmdline-tools/latest` (official Linux zip from developer.android.com), then `sdkmanager "platform-tools"` plus the platform and build-tools versions `flutter doctor` asks for.
- [ ] **Step 4: PATH and env.** Add to `~/.config/fish/config.fish` (owner's login shell) and `~/.zshrc`: Flutter `bin`, `~/Android/Sdk/platform-tools`, `ANDROID_HOME=~/Android/Sdk`, `CHROME_EXECUTABLE=/usr/bin/chromium`.
- [ ] **Step 5: Licenses.** `flutter doctor --android-licenses` (accept all).
- [ ] **Step 6: Verify.** Run `flutter doctor`. Expected: checkmarks for Flutter, Android toolchain, Chrome. Linux desktop and Android Studio warnings are fine (not used).

### Task 2: Scaffold, router and placeholder screens

**Files:**
- Create (via `flutter create`): `pubspec.yaml`, `android/`, `web/`, `lib/main.dart`
- Create: `lib/router.dart`, `lib/screens/placeholder_screen.dart`, `lib/screens/not_found_screen.dart`
- Modify: `analysis_options.yaml`, `.gitignore`
- Delete: `test/widget_test.dart` (counter demo)
- Test: `test/router_test.dart`

**Interfaces:**
- Produces: `GoRouter createRouter({String initialLocation = '/'})` in `lib/router.dart`; `class CodagameApp extends StatelessWidget` in `lib/main.dart` (holds one router from `createRouter()`); `PlaceholderScreen({required String title})`; `NotFoundScreen()`.

- [ ] **Step 1: Scaffold.** In the repo root: `flutter create --project-name codagame --org com.codagame --platforms android,web .` then `flutter pub add go_router`. Merge `.gitignore`: keep Flutter's entries and add `.env`, `.superpowers/`, `graphify-out/`, `__pycache__/`.
- [ ] **Step 2: Strict analysis.** `analysis_options.yaml` includes `package:flutter_lints/flutter.yaml` and sets `analyzer.language`: `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`.
- [ ] **Step 3: Write the failing test** `test/router_test.dart`. Helper pumps `MaterialApp.router(routerConfig: createRouter(initialLocation: url))` then `pumpAndSettle`.

```dart
const cases = {
  '/': 'Beranda',
  '/path': 'Peta jalur',
  '/lesson/abc': 'Pelajaran abc',
  '/lesson/abc/done': 'Selesai!',
  '/project/html-basics': 'Mini proyek html-basics',
  '/reward/html-basics': 'Kotak hadiah',
  '/auth': 'Masuk',
  '/settings': 'Pengaturan',
};
// for each: expect(find.text(title), findsOneWidget) and the title is a semantics header.
// '/abc': expect 'Halaman nggak ketemu'; tap 'Balik ke beranda'; expect 'Beranda'.
// '/lesson/html-basics/01-what-is-html': expect 'Halaman nggak ketemu' (slash ids are decided in M1).
```

- [ ] **Step 4: Run it, expect FAIL.** `flutter test test/router_test.dart` fails: `createRouter` not defined.
- [ ] **Step 5: Implement.** `PlaceholderScreen`: `Scaffold` > `SafeArea` > `Center` > `Semantics(header: true)` > `Text(title)` in `textTheme.headlineSmall`. `NotFoundScreen`: same layout with title "Halaman nggak ketemu" and a `TextButton` "Balik ke beranda" calling `context.go('/')`. `createRouter`: one `GoRoute` per path in the table (`:id`, `:chapterId` params; `/lesson/:id/done` as a sub-route of `/lesson/:id`), `errorBuilder` returns `NotFoundScreen`. `main.dart`: `runApp(const CodagameApp())`; `MaterialApp.router(title: 'Codagame', routerConfig: ...)` with default Material 3 theme.
- [ ] **Step 6: Run it, expect PASS.** `flutter test`, then `dart format --set-exit-if-changed .` and `flutter analyze` with no issues.
- [ ] **Step 7: Commit.** `feat: scaffold Flutter app with go_router placeholder routes`

### Task 3: Folders, docs and first run

**Files:**
- Create: `.gitkeep` in `lib/widgets/`, `lib/exercises/`, `lib/sandbox/`, `lib/logic/`, `lib/store/`, `lib/supabase/`, `lib/theme/`, `content/`, `assets/`, `supabase/migrations/`, `supabase/tests/`, `test/logic/`, `test/content/`
- Create: `README.md`, `PROGRESS.md`, `DECISIONS.md`, `.env.example`

- [ ] **Step 1: Folders** per CLAUDE.md section 12, each with `.gitkeep`.
- [ ] **Step 2: `.env.example`** with `SUPABASE_URL=` and `SUPABASE_ANON_KEY=` and one comment line: values are passed with `--dart-define-from-file=.env` (wired in M4).
- [ ] **Step 3: `README.md`** (Indonesian): what the app is; install steps from Task 1; run on Chrome (`flutter run -d chrome`); run on the phone (enable developer options and USB debugging, plug in, `flutter devices`, `flutter run`; wireless: `adb pair` / `adb connect`); hot reload (`r`), restart (`R`); checks (`dart format`, `flutter analyze`, `flutter test`).
- [ ] **Step 4: `DECISIONS.md`** with: org `com.codagame`; platforms android+web only; one shared `PlaceholderScreen` until each milestone builds its real screen; hash URL strategy kept for now; slash lesson ids deferred to M1; Java 17 via pacman, Flutter in `~/development/flutter`, Android SDK in `~/Android/Sdk`.
- [ ] **Step 5: `PROGRESS.md`**: M0 done/not done, next step (pick the new UI style, then M0b design system), how to try it on the phone, "Butuh dari pemilik" (try it on the phone; choose UI style direction; antislop mode).
- [ ] **Step 6: Verify web build.** `flutter build web` succeeds; `flutter run -d chrome` opens Beranda; visiting `/#/abc` shows the not-found screen.
- [ ] **Step 7: Verify the phone (owner).** Phone plugged in, `flutter run`: Beranda shows; Android back on Beranda exits the app.
- [ ] **Step 8: Commit.** `docs: add README, progress, decisions and project folders`
