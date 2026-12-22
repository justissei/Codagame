# M0b Design System ("Lantai tegel") Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the Lantai tegel theme (light and dark, following the phone), the tile progress widget, a panel, a bottom navigation shell, and Beranda built from the approved sketch with static demo data.

**Architecture:** Colour tokens live in one `Palette` `ThemeExtension`, with `light` and `dark` constants. `buildTheme` turns a palette into Material 3 `ThemeData`, and `main.dart` wires both themes with `ThemeMode.system`. A go_router `ShellRoute` wraps `/`, `/path` and `/settings` in a scaffold with a `NavigationBar`. Beranda is a new `HomeScreen` that reads demo values from one file.

**Tech Stack:** Flutter 3.50.3, `material_ui` ^1.1.0, go_router ^18.2.1, and flutter_test. Lexend static TTFs are bundled as assets. There are no new packages.

**Spec:** `docs/superpowers/specs/2026-12-21-ui-style-design.md` (approved 2026-12-22). The approved sketch is `.impeccable/mocks/decision/assigned.html`, which is not committed; its text and values are copied below where needed.

## Global Constraints

- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`, because the Flutter one is deprecated in this SDK.
- Colours come only from `Palette`. Widgets use no raw hex.
- Never use a shadow, gradient, blur or elevation: set `elevation: 0` everywhere it is themable.
- Radius is 6 for panels, buttons and the nav indicator, and 2 for tiles. Nothing is pill-shaped.
- Spacing snaps to the 4 px module: 4, 8, 12, 16, 20, 24, 32. Screen side padding is 20.
- Touch targets are at least 48 dp.
- Content is centred with a max width of 720.
- Type is Lexend 400/500/600 at sizes 13 (meta), 15 (body), 16 (button), 18 (brand) and 24 (screen title).
- Copy is casual Indonesian with no em dash (antislop R-02). Code, names and commits are in English.
- Before every commit, `dart format --set-exit-if-changed .`, `flutter analyze` and `flutter test` must all pass.
- The work happens on branch `m0b-design-system`. Do not push to `main`.

## Review Focus

1. **Narrow phone with large text:** a 320 dp wide screen at `textScaler` 1.3 should not overflow on Beranda. Covered by the Task 4 test `home fits 320 wide at 1.3 text scale`.
2. **Phone in dark mode:** every text pair should meet AA in the dark palette, and Beranda should build dark. Covered by the Task 1 contrast tests and the Task 4 test `home builds in dark theme`.
3. **Chapter at 0 done or fully done:** at 0 done, tile 0 is "next". When fully done, there should be no "next" tile and no crash. Out-of-range input should be clamped. Covered by the Task 2 `tileStateAt` tests.
4. **Wide web window (1280 wide):** the Beranda column should be no wider than 720 and centred. Covered by the Task 4 test `home content capped at 720`.
5. **Screen reader:** the tile floor should be read as one sentence ("HTML dasar, 3 dari 10 pelajaran selesai"), not ten unlabeled tiles. Covered by the Task 2 test `floor exposes one semantics label`.

---

### Task 1: Palette, theme and bundled Lexend

**Files:**
- Create: `lib/theme/palette.dart`, `lib/theme/app_theme.dart`, `assets/fonts/Lexend-Regular.ttf`, `assets/fonts/Lexend-Medium.ttf`, `assets/fonts/Lexend-SemiBold.ttf`, `assets/fonts/OFL.txt`
- Modify: `pubspec.yaml`, `lib/main.dart`
- Test: `test/theme/contrast_test.dart`

**Interfaces:**
- Produces:
  - `class Palette extends ThemeExtension<Palette>` with final `Color` fields `ground, surface, ink, inkMuted, tileSage, tileOchre, tileEmpty, terracotta, action, onAction`.
  - `static const Palette light`, `static const Palette dark`.
  - `copyWith` and `lerp`, where `lerp` returns `this` when `t < 0.5`, otherwise `other`, because no themed colour animation is needed.
  - `ThemeData buildTheme(Palette p, Brightness b)` in `app_theme.dart`.
  - Widgets read the palette as `Theme.of(context).extension<Palette>()!`.

**Values (light / dark):**

| field | light | dark |
|---|---|---|
| ground | `#E8ECE4` | `#1C2420` |
| surface | `#F6F7F2` | `#252E29` |
| ink | `#26332D` | `#E3E8E0` |
| inkMuted | `#5D6B63` | `#A9B5AE` |
| tileSage | `#7E9A84` | `#7E9A84` |
| tileOchre | `#C9A15A` | `#C9A15A` (builder call) |
| tileEmpty | `#DCE1D7` | `#303A34` (builder call) |
| terracotta | `#B5654A` | `#D98A6E` (builder call, same as dark action) |
| action | `#9E553C` | `#D98A6E` |
| onAction | `#FFFFFF` | `#1C2420` |

- [ ] **Step 1: Download Lexend static fonts and the licence**

```bash
base=https://raw.githubusercontent.com/googlefonts/lexend/main
mkdir -p assets/fonts
for w in Regular Medium SemiBold; do curl -fsSL -o assets/fonts/Lexend-$w.ttf $base/fonts/lexend/ttf/Lexend-$w.ttf; done
curl -fsSL -o assets/fonts/OFL.txt $base/OFL.txt
file assets/fonts/*.ttf
```
Expected: three files reported as `TrueType Font data`.

- [ ] **Step 2: Declare the fonts in `pubspec.yaml`.** Use family `Lexend` with weights 400, 500 and 600 mapped to the three files. Also add `assets/fonts/OFL.txt` under `assets:`. Remove the `.gitkeep` from `assets/` only if it is in `assets/fonts/`.

- [ ] **Step 3: Write the failing test `test/theme/contrast_test.dart`.** It has a local `double contrast(Color a, Color b)` that implements the WCAG relative-luminance formula. For each of `Palette.light` and `Palette.dark`, it checks:
  - `ink`/`ground` ≥ 4.5
  - `ink`/`surface` ≥ 4.5
  - `inkMuted`/`ground` ≥ 4.5
  - `inkMuted`/`surface` ≥ 4.5
  - `onAction`/`action` ≥ 4.5
  - `terracotta`/`surface` ≥ 3.0 (non-text outline)

  A third test, `buildTheme uses Lexend and no elevation`, asserts these on `buildTheme(Palette.light, Brightness.light)`:
  - `.textTheme.bodyMedium!.fontFamily == 'Lexend'`
  - `.textTheme.bodyMedium!.fontSize == 15`
  - `.extension<Palette>() == Palette.light`
  - `.scaffoldBackgroundColor == Palette.light.ground`

- [ ] **Step 4: Run it.** Run `flutter test test/theme/contrast_test.dart`. Expected: compile FAIL because `Palette` is not defined.

- [ ] **Step 5: Implement `palette.dart` and `buildTheme`.** `buildTheme` sets:
  - `useMaterial3`, `fontFamily: 'Lexend'`, and a `ColorScheme` built from the palette (`primary: action`, `onPrimary: onAction`, `surface: surface`, `onSurface: ink`, `brightness: b`).
  - `scaffoldBackgroundColor: ground` and `extensions: [p]`.
  - `splashFactory: InkRipple.splashFactory`, because the Android default sparkle is an effect the spec bans.
  - Text theme with explicit sizes: `bodySmall` 13 w400 inkMuted, `bodyMedium` 15 w400 ink, `labelLarge` 16 w500, `titleMedium` 18 w600, `headlineSmall` 24 w600 (height 1.25).
  - `filledButtonTheme` with `backgroundColor: action`, `foregroundColor: onAction`, `minimumSize: Size(48, 48)`, padding vertical 14, radius 6, elevation 0.
  - `navigationBarTheme` with `backgroundColor: surface`, `height: 72`, `elevation: 0`, `indicatorColor: tileEmpty`, `indicatorShape` a `RoundedRectangleBorder` with radius 6, and `labelTextStyle` 12 inkMuted, or ink w500 when selected.
  - `appBarTheme` with elevation 0 and `scrolledUnderElevation: 0`.

- [ ] **Step 6: Wire `main.dart`.** In `MaterialApp.router`, set `theme: buildTheme(Palette.light, Brightness.light)`, `darkTheme: buildTheme(Palette.dark, Brightness.dark)` and `themeMode: ThemeMode.system`. In `main()`, register the OFL licence before `runApp`: `LicenseRegistry.addLicense` yields `LicenseEntryWithLineBreaks(['Lexend'], await rootBundle.loadString('assets/fonts/OFL.txt'))`.

- [ ] **Step 7: Run all tests and checks.** Run `dart format --set-exit-if-changed . && flutter analyze && flutter test`. Expected: all pass. If a dark builder-call colour fails, adjust that colour only, and note it for DECISIONS in Task 5.

- [ ] **Step 8: Commit.** Message: `feat: add tegel palette, light/dark theme and bundled Lexend`.

---

### Task 2: Tile and tile floor

**Files:**
- Create: `lib/widgets/tile_floor.dart`
- Test: `test/widgets/tile_floor_test.dart`

**Interfaces:**
- Consumes: `Palette` (Task 1).
- Produces:
  - `enum TileState { empty, next, finished }`.
  - `TileState tileStateAt(int index, {required int done, required int total})`, where `done` is clamped to `0..total`.
  - `class TileFloor extends StatelessWidget { const TileFloor({required this.label, required this.done, required this.total}); }`: a 5-column square grid with gap 4.

- [ ] **Step 1: Write the failing tests:**
  - `tileStateAt`:
    - `done: 3, total: 10`: indices 0 to 2 are `finished`, 3 is `next`, 4 to 9 are `empty`.
    - `done: 0`: index 0 is `next`.
    - `done: 10, total: 10`: every index is `finished` and none is `next`.
    - `done: 12, total: 10` is treated like 10.
    - `done: -1` is treated like 0.
  - `floor renders total tiles`: pump `TileFloor(label: 'HTML dasar', done: 3, total: 10)` inside `MaterialApp(theme: buildTheme(Palette.light, Brightness.light))`, then find 10 `CustomPaint` descendants of `TileFloor` whose painter is a `TilePainter`.
  - `floor exposes one semantics label`: `find.bySemanticsLabel('HTML dasar, 3 dari 10 pelajaran selesai')` finds one widget.

- [ ] **Step 2: Run them.** Run `flutter test test/widgets/tile_floor_test.dart`. Expected: FAIL because the code is not defined.

- [ ] **Step 3: Implement.** Add a public `TilePainter(TileState state, Palette p)` (a `CustomPainter`) with radius-2 tiles:
  - `empty`: fills `tileEmpty`.
  - `next`: fills `surface` with a 2 px inner `terracotta` stroke.
  - `finished`: fills `tileSage`, draws `tileOchre` quarter circles of radius 0.38×side at the top-left and bottom-right corners, and a `ground` centre circle of radius 0.2×side. This is the motif from the sketch.
  - `shouldRepaint` compares state and palette.

  `TileFloor` wraps a `GridView.count(crossAxisCount: 5, mainAxisSpacing: 4, crossAxisSpacing: 4, shrinkWrap: true, physics: NeverScrollableScrollPhysics())` in `Semantics(label: '$label, $done dari $total pelajaran selesai', excludeSemantics: true)`, using the clamped `done`. Animation is out: the tile settle needs a real "lesson finished" event, which arrives in M1/M5.

- [ ] **Step 4: Run the tests.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: add tile floor progress widget`.

---

### Task 3: Panel and navigation shell

**Files:**
- Create: `lib/widgets/panel.dart`, `lib/widgets/app_shell.dart`
- Modify: `lib/router.dart`, `test/router_test.dart`

**Interfaces:**
- Consumes: `Palette`.
- Produces:
  - `class Panel extends StatelessWidget { const Panel({required this.child, this.padding = const EdgeInsets.all(20)}); }`: a surface fill with radius 6 and no border or shadow.
  - `class AppShell extends StatelessWidget { const AppShell({required this.location, required this.child}); }`: a `Scaffold` whose `bottomNavigationBar` is a `NavigationBar` with three destinations, in order:
    - "Beranda" `/` (`Icons.home_outlined`)
    - "Jalur" `/path` (`Icons.route_outlined`)
    - "Pengaturan" `/settings` (`Icons.settings_outlined`)

    The selected index comes from `location`, and a tap calls `context.go(path)`.
  - Router: a `ShellRoute(builder: (c, s, child) => AppShell(location: s.uri.path, child: child))` wraps `/`, `/path` and `/settings`. The other routes stay outside the shell, so lessons are full screen.

- [ ] **Step 1: Update `test/router_test.dart`.** Add these tests:
  - `/path`, `/settings` and `/` show a `NavigationBar`.
  - `/lesson/x` and `/auth` do not.
  - Tapping the "Jalur" label on `/` shows the header "Peta jalur".
  - Tapping "Pengaturan" shows "Pengaturan" as a header. Use `find.bySemanticsLabel` with `isHeader` matching the existing style.

  Leave the existing `/` title case as is for now; Task 4 replaces it.

- [ ] **Step 2: Run them.** Run `flutter test test/router_test.dart`. Expected: the new cases FAIL.

- [ ] **Step 3: Implement `Panel`, `AppShell` and the `ShellRoute`.** The test pump for the router needs the theme, so add `theme: buildTheme(Palette.light, Brightness.light)` to the test's `MaterialApp.router` helper.

- [ ] **Step 4: Run all tests.** Expected: PASS.

- [ ] **Step 5: Commit.** Message: `feat: add bottom navigation shell and panel`.

---

### Task 4: Beranda

**Files:**
- Create: `lib/screens/home_screen.dart`, `lib/screens/home_demo_data.dart`
- Modify: `lib/router.dart` (`/` builds `HomeScreen`), `test/router_test.dart` (the `/` case)
- Test: `test/screens/home_screen_test.dart`

**Interfaces:**
- Consumes: `Palette`, `buildTheme`, `Panel`, `TileFloor`.
- Produces: `class HomeScreen extends StatelessWidget`.
- `home_demo_data.dart` starts with the comment `// Demo values until real progress exists (M1 content, M5 streak/XP). Replace, do not extend.` It holds these consts:
  - `demoStreakDays = 4`
  - `demoXp = 120`
  - `demoChapter = 'HTML dasar'`
  - `demoLessonTitle = 'Judul dan paragraf'`
  - `demoLessonNumber = 4`
  - `demoLessonMinutes = 4`
  - `demoDone = 3`
  - `demoTotal = 10`
  - `demoLessonRoute = '/lesson/html-basics-04'`
  - `demoOtherChapters = ['CSS dasar', 'JavaScript dasar']`

**Layout:** the copy is exact, from the sketch. Lay it out top to bottom, inside `SafeArea`, then `Center`, then `ConstrainedBox(maxWidth: 720)`, then a `ListView` with horizontal padding 20:
1. Top row: "Codagame" (`titleMedium`) on the left. On the right, "4 hari" and "120 XP" (`bodyMedium`, number bold ink, unit inkMuted) with a gap of 16. Wrap them in `Semantics(label: 'Streak 4 hari, 120 XP')`. Padding is top 20, bottom 8.
2. Gap 16, then a `Panel` containing:
   - "Lanjut dari kemarin · HTML dasar" (`bodySmall`)
   - gap 4, then "Judul dan paragraf" (`headlineSmall`, header semantics)
   - gap 4, then "Pelajaran 4 · 4 menit" (`bodySmall`)
   - gap 16, then a full-width `FilledButton` "Lanjutkan pelajaran" calling `context.go(demoLessonRoute)`.
3. Gap 24, then a row with "HTML dasar" (15 w500) on the left and "3 dari 10 selesai" (`bodySmall`) on the right. Gap 12, then `TileFloor(label: 'HTML dasar', done: 3, total: 10)`.
4. Gap 20, then one `Panel(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14))` per other chapter, 8 apart, each holding the name (`bodyMedium`) and "Belum mulai" (`bodySmall`). These rows are not tappable, because they show status only. Peta jalur is the nav's job.
5. Bottom padding 24.

- [ ] **Step 1: Write the failing tests `test/screens/home_screen_test.dart`.** Pump through `createRouter()` with both themes, using a helper `pumpHome(tester, {Size size = const Size(390, 844), double textScale = 1, ThemeMode mode = ThemeMode.light})`. The cases:
  - `home shows sketch copy`: finds "Codagame", "Judul dan paragraf", "Lanjutkan pelajaran", "3 dari 10 selesai", "CSS dasar", "JavaScript dasar", and two "Belum mulai".
  - `continue opens the lesson route`: tapping "Lanjutkan pelajaran" shows the header "Pelajaran html-basics-04".
  - `home builds in dark theme`: in `ThemeMode.dark`, `Theme.of(context).extension<Palette>() == Palette.dark` and `tester.takeException()` is null.
  - `home fits 320 wide at 1.3 text scale`: with size 320×640, `TextScaler.linear(1.3)` via `MediaQuery` and `tester.takeException()` null.
  - `home content capped at 720`: at size 1280×800, `tester.getSize(find.byType(ListView)).width <= 720`.
  - `continue button is at least 48 tall`: `tester.getSize(find.byType(FilledButton)).height >= 48`.

  Set the size with `tester.view.physicalSize` and `devicePixelRatio = 1`, and use `addTearDown(tester.view.reset)`.

- [ ] **Step 2: Run them.** Run `flutter test test/screens/home_screen_test.dart`. Expected: FAIL because `HomeScreen` is not defined.

- [ ] **Step 3: Implement `HomeScreen` and the demo data.** Point `/` at `HomeScreen`. In `test/router_test.dart`, change the `/` case to expect the text "Lanjutkan pelajaran" instead of the "Beranda" header.

- [ ] **Step 4: Run all checks.** Run `dart format --set-exit-if-changed . && flutter analyze && flutter test`. Expected: all pass.

- [ ] **Step 5: Commit.** Message: `feat: build Beranda from tegel sketch with demo data`.

---

### Task 5: Verify on device and web, review, DESIGN.md, docs

**Files:**
- Create: `DESIGN.md`
- Modify: `DECISIONS.md`, `PROGRESS.md`

- [ ] **Step 1: Run on the emulator.** With `codagame_pixel` running, `flutter run -d emulator-5554`. Take screenshots with `adb exec-out screencap -p` in light mode, then in dark mode (switch with `adb shell cmd uimode night yes`, and back with `no`). Tap "Lanjutkan pelajaran", Jalur, Pengaturan and Beranda, and use system back. Record each result.

- [ ] **Step 2: Check the web build.** Run `flutter build web` and serve `build/web`. Use agent-browser to screenshot at 390×844 and 1280×800, then click "Lanjutkan pelajaran" and each nav item. Check that the console shows no errors.

- [ ] **Step 3: Run the impeccable finish review inline (no subagent).** Run `.claude/skills/impeccable/scripts/impeccable surface-brief write lib/screens/home_screen.dart <body-file>`, where the body file holds the direction contract from the spec. Then critique the screenshots against the craft floor, and fix what fails before moving on.

- [ ] **Step 4: Write `DESIGN.md`.** Cover: the direction contract; the token tables, including the dark builder-call values; type, spacing, radius and motion rules; the tile motif and where it may be used; the rules from the declined challengers; and the dials line `Dial: ENERGY 1 / RHYTHM 2 / MOTION 1`.

- [ ] **Step 5: Update `DECISIONS.md`.** Add these entries:
  - Lexend is bundled with its OFL licence registered, and there is no `google_fonts`.
  - Palette is a `ThemeExtension`.
  - The dark colours for tileOchre, tileEmpty and terracotta are builder calls.
  - `InkRipple` replaces sparkle.
  - The primary button is a themed `FilledButton` with no wrapper widget.
  - A `ShellRoute` provides the bottom nav for `/`, `/path` and `/settings`.
  - Beranda shows demo data until M1/M5.
  - The tile settle animation is deferred until there is a finish event.
  - antislop mode is "during".

- [ ] **Step 6: Update `PROGRESS.md`.** Mark M0b done, add how to try it on the emulator, list the next step (M1), and record "Butuh dari pemilik: none".

- [ ] **Step 7: Run all checks and commit.** Run all checks, then commit with message `docs: add DESIGN.md and M0b progress`.

- [ ] **Step 8: Report the antislop Delivery Gate.** Write a full PASS/FAIL report backed by the click-through evidence from Steps 1 and 2. R-27 states are N/A for now, since there is no data loading before M1, and the report says so.
