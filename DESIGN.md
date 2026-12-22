# DESIGN.md: Lantai tegel

Source of truth for Codagame's look. Spec and reasoning: `docs/superpowers/specs/2026-12-21-ui-style-design.md` (approved 2026-12-22). Code: `lib/theme/`.

Dial: ENERGY 1 / RHYTHM 2 / MOTION 1

## Direction contract

- **THESIS:** Progress is a floor you lay one tile at a time; the app refuses the bright gamified scoreboard most learning apps ship.
- **OWN-WORLD:** Cool grey-green ground like a shaded tile floor, three tile pigments (sage, terracotta, ochre) and one deep green ink. Flat fields, small radius, no elevation. The tile motif appears only where it means progress.
- **STORY:** The learner opens the app, sees the one lesson to continue, taps it; back home, a new tile is laid in the chapter floor. When the daily goal is met, the screen says it is enough for today.
- **MODE:** Operate. Phone first; the same UI ships to web.

## Colour (`Palette` ThemeExtension)

| Token | Light | Dark | Use |
|---|---|---|---|
| ground | `#E8ECE4` | `#1C2420` | screen background |
| surface | `#F6F7F2` | `#252E29` | panels, rows, nav bar, next tile |
| ink | `#26332D` | `#E3E8E0` | text |
| inkMuted | `#5D6B63` | `#A9B5AE` | meta text, inactive nav |
| tileSage | `#7E9A84` | `#7E9A84` | finished tile |
| tileOchre | `#C9A15A` | `#C9A15A` | finished tile motif |
| tileEmpty | `#DCE1D7` | `#303A34` | empty tile, nav indicator |
| terracotta | `#B5654A` | `#D98A6E` | next-tile outline |
| action | `#9E553C` | `#D98A6E` | primary button fill |
| onAction | `#FFFFFF` | `#1C2420` | primary button text |

Theme follows the phone's setting. Every text pair is AA, enforced by `test/theme/contrast_test.dart`. Widgets never use raw hex. Error and success colours arrive in M2 from the same earth range.

## Type

Lexend 400/500/600, bundled in `assets/fonts/` (OFL licence registered in the app). Chosen because it was designed for reading fluency, which suits beginners reading on phones for long stretches. Scale: 13 meta, 15 body, 16 button, 18 brand, 24 screen title. Code font is picked in M3.

## Space, shape, depth

- 4 px module: 4, 8, 12, 16, 20, 24, 32. Screen side padding 20.
- Radius 6 for panels, buttons, nav indicator; 2 for tiles. Nothing pill-shaped.
- No shadow, gradient, blur or elevation anywhere. Separation is ground vs surface.
- Touch targets at least 48 dp. Content centred, max width 720.

## Motion

Press ripple (`InkRipple`, not the Android sparkle) and default route transitions only. One moment is allowed later: a newly finished tile settles in (about 250 ms) when a real finish event exists, off under reduce-motion.

## Components

- `Panel` (`lib/widgets/panel.dart`): surface field, radius 6, padding 20 (rows use 16/14).
- Primary button: themed `FilledButton`, full width in panels.
- `TileFloor` (`lib/widgets/tile_floor.dart`): 5 columns, gap 4, max 360 wide. States: empty (plain), next (terracotta 2 px outline), finished (sage with ochre quarter circles at two corners and a ground-coloured centre dot). Read by screen readers as one sentence. The motif is used for chapter progress only, never as decoration.
- `AppShell` (`lib/widgets/app_shell.dart`): bottom nav Beranda, Jalur, Pengaturan. Lesson, project, reward and auth screens are full screen.

## Rules

- Three tile pigments plus ink on a screen, nothing else.
- One focal point per screen; on Beranda it is the next lesson.
- No eyebrow label above a heading.
- The daily goal has a fixed capacity; when full the app says "cukup untuk hari ini" (M5).
- No logo or mascot until the owner provides one; the name is set as text.
