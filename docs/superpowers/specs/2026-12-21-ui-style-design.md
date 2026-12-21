# Codagame UI style: "Lantai tegel"

Date: 2026-12-21. Status: waiting for owner approval. Feeds M0b (design system).

## Intent and why

The old design (glass, aurora) felt heavy and overdone. The owner named two culprits: stacked visual effects and loud colour. The owner wants the app to feel light when it opens, simple, calm, warm and cool at once ("hangat, adem"), and comfortable for long use. The users are Indonesian beginners on phones, often bored quitters of online courses (PRODUCT.md). A style that is quiet and familiar, with one clear thing to do per screen, should make them want to come back tomorrow without feeling pushed.

## Goals

- Opening the app feels light: flat colour fields, no effects, one focal point.
- Colours are muted earth and leaf tones; nothing glows or shouts.
- Progress feels like something built, tile by tile, not a score to chase.
- Readable for long sessions on a phone, in daylight and in bed at night.

## Non-goals

- No logo or mascot (none exists; do not invent one, R-23).
- No illustrations or decorative imagery beyond the tile motif.
- Screens other than the design-system showcase and Beranda are styled in their own milestones.

## Anti-goals (failure even if it works)

- Any blur, glow, gradient, or drop shadow.
- More than three pigments plus ink on one screen.
- Tile pattern used as wallpaper or decoration outside progress.
- Anything that reads as a game score board or a feed.

## Approaches considered

Chosen on the impeccable decision page (code-led round, seed:6d07e41477756bff):

1. **Lantai tegel** (chosen): old Indonesian cement floor tiles. Muted sage, terracotta and ochre on a cool grey-green ground; each finished lesson becomes one patterned tile. Warm and cool together, familiar, and gives progress a physical form.
2. **Buku tulis**: a lined school notebook with blue ink. Most familiar, but the most common learning-app look, and ruled paper risks becoming a costume.
3. **Yang biasa**: standard Material app, white rounded cards, green accent. Tidy but interchangeable with any other app.

Six catalog challengers were declined (strobing barcode, construction grid poster, star atlas, Metro tiles, vertical feed, cassette j-card). One discipline from each was folded into the chosen direction (see Rules).

## Direction contract

- **THESIS:** Progress is a floor you lay one tile at a time; the app refuses the bright gamified scoreboard most learning apps ship.
- **OWN-WORLD:** Cool grey-green ground like a shaded tile floor, three tile pigments (sage, terracotta, ochre) and one deep green ink. Flat fields, small radius, no elevation. The tile motif (quarter circles at two corners, a round centre) appears only where it means progress.
- **STORY:** The learner opens the app, sees the one lesson to continue, taps it; back home, a new tile is laid in the chapter floor. When the daily goal is met, the screen says it is enough for today.
- **FIRST VIEWPORT (Beranda, 390x844):** Top bar: "Codagame" text left, streak days and XP right. One "continue" panel: chapter label, lesson title, minutes, full-width terracotta button "Lanjutkan pelajaran". Below: current chapter name with "3 dari 10 selesai", then a 5-column tile floor (finished tiles patterned, the next tile outlined in terracotta, the rest plain). Then other chapters as flat rows. Bottom navigation: Beranda, Jalur, Pengaturan.
- **FORM:** Assigned direction, grounded list position 3; seed:6d07e41477756bff.
- **FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"

## Tokens

Light (default):

| Role | Hex | Check |
|---|---|---|
| ground | `#E8ECE4` | |
| surface (panels, rows, nav) | `#F6F7F2` | |
| ink (text) | `#26332D` | 11.0:1 on ground, 12.2:1 on surface |
| ink-muted | `#5D6B63` | 4.7:1 on ground, 5.2:1 on surface |
| tile-sage (finished tile) | `#7E9A84` | decorative, status also in text |
| tile-ochre (tile motif) | `#C9A15A` | decorative |
| tile-empty | `#DCE1D7` | decorative |
| terracotta (next-tile outline) | `#B5654A` | 4.0:1 on surface (non-text, needs 3:1) |
| action (primary button fill) | `#9E553C` | white text 5.5:1 |

Dark (follows the phone's system setting):

| Role | Hex | Check |
|---|---|---|
| ground | `#1C2420` | |
| surface | `#252E29` | |
| ink | `#E3E8E0` | 12.8:1 / 11.3:1 |
| ink-muted | `#A9B5AE` | 7.5:1 / 6.6:1 |
| action (button fill, dark text `#1C2420`) | `#D98A6E` | 5.9:1 |
| tile-sage | `#7E9A84` | 5.2:1 on ground |

Error and success colours are added in M2 when answer feedback exists, chosen from the same earth range and checked to AA.

- **Type:** Lexend (regular 400, medium 500, semibold 600), bundled as a font asset, not fetched. Reason: Lexend was designed to reduce visual stress and improve reading fluency, which suits beginners reading on phones for long stretches. Code uses a monospace face picked in M3 with the editor. Scale: 13 (meta), 15 (body), 16 (button), 18 (brand), 24 (screen title).
- **Spacing:** one 4 px tile module; spacings 4, 8, 12, 16, 20, 24, 32. Screen side padding 20.
- **Radius:** 6 for panels and buttons, 2 for tiles. Nothing pill-shaped.
- **Elevation:** none. Separation by colour fields (ground vs surface) only.
- **Touch targets:** at least 48x48 dp (Android guidance, above CLAUDE.md's 44 px).
- **Motion (dial 1):** press feedback and screen transitions only, 150 to 200 ms. One moment allowed: a newly finished tile settles into place (about 250 ms). Everything off under the system reduce-motion setting.
- **Large screens:** content centred, max width 720.

## Rules (raises from declined challengers)

- Palette locked to three tile pigments plus ink; nothing else on screen (from the barcode world's total palette discipline).
- Every size and gap snaps to the 4 px tile module (from the construction grid).
- Zero shadow, zero gradient, zero blur: flat fields only (from Metro tiles).
- Beranda owns one thing: the next lesson (from the vertical feed).
- The daily goal has a fixed capacity; when full, the app says "cukup untuk hari ini" (from the cassette j-card's fixed side length).

## Dials (antislop)

Reading this as: a phone-first learning app for Indonesian beginners, in a flat Indonesian tile-floor language, dial ENERGY 1 / RHYTHM 2 / MOTION 1.

## How it gets built (owner delegated the how)

- Flutter `ThemeData` from the tokens above, in `lib/theme/`, light and dark, following the system setting. Material 3 components, themed, not replaced.
- Lexend TTF files in `assets/fonts/`, declared in `pubspec.yaml`. No `google_fonts` package: it fetches at runtime, which breaks the offline promise.
- The tile is one small `CustomPainter` widget with states: empty, next, finished. Used for chapter progress only.
- M0b delivers: the theme, the tile widget, a reusable primary button and panel, Beranda built from the sketch with static demo data (labelled as such in code), and tests for theme contrast pairs and tile states.

## Left to the builder

- Exact tile painter geometry, within the motif described.
- The monospace face for code (M3).
- Error and success colours (M2).

## Open for the owner

- Dark mode: proposed to follow the phone's setting. Say if you want light only.
