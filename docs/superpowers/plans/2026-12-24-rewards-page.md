# Rewards page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A Hadiah tab with the streak stickers and the chapter boxes, and a bottom menu that names only the open tab.

**Architecture:** The longest streak comes from the same walk as the current one, so earned stickers follow the synced activity and need no table.

**Spec:** `docs/superpowers/specs/2026-12-24-rewards-page-design.md`

## Global Constraints

- No new package, no server change. Copy in casual Indonesian, no guilt about a lost streak.

## Review Focus

- A broken streak keeps its stickers; the days left count from the current streak.
- Merged activity from another phone can raise the longest streak.
- A chapter without lessons cannot be tapped.
- 320 px wide at text scale 1.5: no overflow, the menu included.

### Task 1: Longest streak

**Files:** `lib/logic/streak.dart`, `lib/logic/rewards.dart`, `lib/store/progress_store.dart`; test `test/logic/streak_test.dart`

**Produces:** `int bestStreakOf(Iterable<Activity>, DateTime today)`, `ProgressStore.bestStreak`, `enum StreakSticker { week, month, hundred }` with `days` and `stickerName`

- [ ] Tests: none, running, broken, bridged by a freeze, days still to come. Implement.

### Task 2: Page and menu

**Files:** create `lib/screens/rewards_screen.dart`; modify `lib/widgets/reward_box.dart`, `lib/widgets/app_shell.dart`, `lib/router.dart`; test `test/screens/rewards_screen_test.dart`, tab tests

- [ ] Tests: sticker states at 6 and 7 days and after a break, the four box states and their taps, tab order, menu labels, small screen with large text. Implement, run `check.sh`, look at rendered shots.
