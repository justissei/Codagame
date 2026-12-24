# Settings pages and app theme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Split Pengaturan into a front page and three category pages, and let the learner choose the app theme.

**Architecture:** `AppTheme` is a `ValueNotifier<ThemeMode>` with its own shared_preferences key, loaded before `runApp`. The category pages are full-screen routes beside the shell and reuse the current panels.

**Spec:** `docs/superpowers/specs/2026-12-24-settings-pages-design.md`

## Global Constraints

- No new package. Copy in casual Indonesian, at most one sentence per setting.
- Nothing half-typed is lost by scrolling, so pages scroll with `SingleChildScrollView`.

## Review Focus

- Phone dark, app "Terang": status bar icons must stay readable.
- A category address opened directly: back must lead to `/settings`.
- Broken or foreign stored theme value: "Ikut HP".
- Signing out: progress is cleared, the app theme is not.
- 320 px wide at text scale 1.5: no overflow on any page.

### Task 1: App theme

**Files:** create `lib/store/app_theme_store.dart`; modify `lib/main.dart`, `lib/router.dart`, `test/support/fixtures.dart`; test `test/store/app_theme_store_test.dart`, `test/app_startup_test.dart`

**Produces:** `AppTheme([ThemeMode])`, `static Future<AppTheme> load()`, `Future<void> choose(ThemeMode)`; `KodelimaApp({required AppTheme theme, load})`; `createRouter({required AppTheme appTheme, ...})`

- [ ] Tests: default is system; a choice survives `load()` and `ProgressStore.clear()`; a wrong value or type loads as system; the running app changes at once, loading screen included; status bar icons follow the shown theme.
- [ ] Implement, run the tests, commit.

### Task 2: Pages

**Files:** rewrite `lib/screens/settings_screen.dart`; create `lib/screens/settings_account_screen.dart`, `settings_learning_screen.dart`, `settings_display_screen.dart`, `lib/widgets/settings_page.dart`; modify `lib/router.dart`; tests in `test/screens/settings_screen_test.dart`, `test/screens/reward_screen_test.dart`

**Produces:** `SettingsPage({required String title, required List<Widget> children})`; routes `/settings/account`, `/settings/learning`, `/settings/display`

- [ ] Tests: each summary in the spec's table; each row opens its page and both back routes return; the existing settings tests on their new page; the theme choice; small screen with large text.
- [ ] Implement, run `check.sh`, look at rendered shots (light, dark, 1.3), commit.

### Task 3: Docs

- [ ] Update `DESIGN.md`, `DECISIONS.md`, `PROGRESS.md`, then commit.
