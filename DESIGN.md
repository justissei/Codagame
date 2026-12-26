# DESIGN.md: Lantai tegel

Source of truth for Kodelima's look. Spec and reasoning: `docs/superpowers/specs/2026-12-21-ui-style-design.md` (approved 2026-12-22). Code: `lib/theme/`.

Dial: ENERGY 1 / RHYTHM 2 / MOTION 2 (owner's choice, 2026-12-25)

## Direction contract

- **THESIS:** Progress is a floor you lay one tile at a time; the app refuses the bright gamified scoreboard most learning apps ship.
- **OWN-WORLD:** Cool grey-green ground like a shaded tile floor, three tile pigments (sage, terracotta, ochre) and one deep green ink. Flat fields, slightly rounded, no elevation. The tile motif appears only where it means progress.
- **STORY:** The learner opens the app, sees the one lesson to continue, taps it; back home, a new tile is laid in the chapter floor. When the daily goal is met, the screen says it is enough for today.
- **MODE:** Operate. Android phone; the web build is frozen.

## Colour (`Palette` ThemeExtension)

| Token | Light | Dark | Use |
|---|---|---|---|
| ground | `#E8ECE4` | `#1C2420` | screen background |
| surface | `#F6F7F2` | `#252E29` | panels, rows, nav bar, next tile |
| ink | `#26332D` | `#E3E8E0` | text |
| inkMuted | `#5D6B63` | `#A9B5AE` | meta text, inactive nav |
| tileSage | `#7E9A84` | `#7E9A84` | finished tile |
| tileOchre | `#C9A15A` | `#C9A15A` | finished tile motif |
| tileEmpty | `#DCE1D7` | `#303A34` | empty tile, nav pill, icon field, skeleton |
| progress | `#638069` | `#7E9A84` | filled part of a bar, at least 3:1 on tileEmpty |
| terracotta | `#B5654A` | `#D98A6E` | next-tile outline |
| action | `#9E553C` | `#D98A6E` | primary button fill |
| onAction | `#FFFFFF` | `#1C2420` | primary button text |
| success | `#3D6B4A` | `#9CC9A7` | right-answer feedback text and icon; "Selesai" in Jalur |
| error | `#A23E2C` | `#EE9A85` | wrong-answer feedback text and icon |
| danger, onDanger | `#B3261E`, `#FFFFFF` | `#C62828`, `#FFFFFF` | fill and text of "Keluar", nothing else |
| flame, ice | `#C2410C`, `#2B6F97` | `#FF8A4C`, `#8CC8E8` | streak icon on Beranda, nothing else |

Theme follows the phone's setting until the learner picks light or dark in Pengaturan > Tampilan; the status bar icons follow the theme shown. Every text pair is AA, enforced by `test/theme/contrast_test.dart`. Widgets never use raw hex. Feedback is always text plus icon, never colour alone.

## Type

Lexend 400/500/600, bundled in `assets/fonts/` (OFL licence registered in the app). Chosen because it was designed for reading fluency, which suits beginners reading on phones for long stretches. Scale, the same in every tab: 24 screen title, 18 box title (a chapter, the next lesson, the account), 16 body and button, 13 note and small button. The bottom nav uses 11, so that "Pengaturan" fits its fifth of a 360 phone, code 14. Code: Atkinson Hyperlegible Mono 400 (`codeFont`), bundled, OFL; made to tell `l 1 I 0 O` apart, which matters when a beginner copies code.

## Space, shape, depth

- 4 px module: 4, 8, 12, 16, 20, 24, 32. Screen side padding 20.
- Boxes: padding 16, 12 apart. Rows: at least 56 high, padding 16/8, 2 apart inside a group; groups 24 apart.
- Radius 16 for cards and panels; 12 for buttons, fields, answer pieces, code and icon fields; 4 for tiles, bars and the inner corners of a group; a capsule for the switch and the nav pill; 20 for dialogs and the top corners of sheets and the nav bar. The radius shrinks with the size of the thing.
- No shadow, gradient, blur or elevation anywhere. Separation is ground vs surface.
- Touch targets at least 48 dp. Content centred, max width 720.

## Motion

Spec: `docs/superpowers/specs/2026-12-25-cards-and-motion-design.md`. Code: `lib/theme/motion.dart`. Everything shows at once under reduce-motion.

- Never linear: `settle` (`easeOutCubic`) for arriving, `springBack` (`easeOutBack`) for a release.
- 200 to 300 ms. Exceptions: the typed name (500), a parsons line (400), a reward box (500), numbers and bars that climb (1000).
- `Rise`: items of a list arrive 35 ms apart, at most eight steps.
- `Pressable`: everything that can be tapped, except a row with a switch, shrinks the moment a finger lands and springs back: to 0.96, or 0.88 for icons, text buttons, tabs and symbol keys, where 0.96 is too little to see. It always goes all the way down first (100 ms), so a quick tap shows too. Nothing else marks a touch: no ripple and no box behind the pressed thing. Keyboard focus and a mouse still get their colour.
- `GrowFromTap` and `GrowIn`: dialogs and the roadmap choice grow out of what was tapped. The report sheet slides up from the bottom, where it stays.
- `Hero`: a class card's icon grows into the top of the class page. `PullToClose`: pulled down more than 110 px, the page closes, and the page below shows meanwhile.
- `ProgressBar` and `CountUp` (`lib/widgets/progress_bar.dart`): bar and number climb together for 1000 ms, slow enough to see the numbers go by (asked by the owner), and again from zero each time they come back on screen; screen readers hear the last number at once.
- `CatchBadge` (`lib/widgets/catch_badge.dart`): springs in, only where there is something to do or see: a box to open or a double XP to start (Koleksi tab), a new class (Kelas tab until that tab is opened, and "Baru" on its card until it is studied).
- Skeletons (`lib/widgets/skeleton.dart`): only for real waiting, namely app start and a code result. They have the shape of what follows and fade into it.
- Launch: a plain ground-coloured Android screen, then "Kodelima" typed in 500 ms while the app loads. Slow frames stretch the typing instead of skipping it.

Older moments: A parsons line that lands in the answer springs from 0.92 to 1 with `Curves.elasticOut` over 400 ms, off under reduce-motion. `Unfold` (finished lessons) opens and closes in 200 ms, pushing what follows down, at once under reduce-motion. A reward box folds its four flaps outward in 500 ms (`easeInOut`), once, when the learner opens it; open at once under reduce-motion.

## Components

- `Panel` (`lib/widgets/panel.dart`): surface field, radius 16, padding 16.
- Primary button: themed `FilledButton`, full width in panels.
- Tiles (`TilePainter`, `lib/widgets/tile_floor.dart`), used by `WeekTiles`. States: empty (plain), next (terracotta 2 px outline), finished (sage with ochre quarter circles at two corners and a ground-coloured centre dot). The motif is used for reached days only, never as decoration; the one exception is a sticker from a reward box.
- Class page (`lib/screens/class_screen.dart`), opened from Kelas, Jalur and Beranda: the class's icon on a 160 px field with the back button, title, description, a progress panel, the lessons as one `RowGroup` (`ClassList`), and one button fixed at the bottom ("Mulai belajar" or "Lanjutkan belajar"), gone once all is done. A lesson row: a 24 px icon of what the lesson teaches and the title over a muted note ("Selesai · 4 menit", "Perlu masuk", "Segera hadir"). "Selesai" is success green at weight 600. Tapping a finished lesson opens its actions under the row, one row at a time, now only "Pelajari ulang" (text 13, 36 high, 48 to the touch); an unfinished lesson opens directly. The next lesson has the 2 px terracotta outline. A locked lesson is muted with a lock at the end of the row; a tap says what comes first and offers to go there. When the whole class waits for another, a panel under the progress says so and the button leads to that class. On the roadmap the class whose turn it is has the text button "Sudah bisa? Ambil ujian" under the main one. Keyboard focus is a 2 px action border.
- Lesson player (`lib/screens/lesson_screen.dart`): close button and a 4 px sage step bar on top; one full-width button at the bottom ("Lanjut" or "Cek jawaban"). Choices are surface panels, min 48 tall, with a 2 px action border when picked. Exercises add a "Lapor" text button right of the step bar, only when an account server exists.
- `TapPiece` (`lib/exercises/tap_piece.dart`): every tappable answer piece (choice, parsons line, fill token, blank). Surface fill, radius 12, min 48, 2 px action border when picked; code pieces are monospace 14 and wrap at spaces. Parsons answer area and fill template sit on a tileEmpty field.
- Parsons drag: hold a line 300 ms to lift it (light haptic). The lifted copy is the same piece at elevation 4, shrunk to 0.94 around the finger over 120 ms (at once under reduce-motion); its source stays at 40% opacity. A 2 px action bar in the gap marks where it lands. Dropping on the pool returns it.
- Code blocks that scroll sideways show a thin scrollbar and a 40 px fade to tileEmpty at the right edge while more code is hidden.
- Hints: offered as a "Minta petunjuk" text button under the feedback after the first wrong answer; each revealed hint is a muted "Petunjuk N" label (bodySmall) over the hint (bodyMedium), 16 apart.
- `MarkdownText` and `CodeBlock` (`lib/widgets/markdown_text.dart`): lesson prose with bold and inline code; code samples on a tileEmpty field, in `codeFont`.
- `CodeEditor` (`lib/widgets/code_editor.dart`): surface field, radius 12, 2 px action border while focused, inkMuted line numbers, at least 8 lines. Long lines scroll with the same bar and fade as code samples (`SideScroll`).
- `SymbolRow` (`lib/widgets/symbol_row.dart`): 48x48 keys on a tileEmpty strip, in place of the bottom button while the phone keyboard is open. Order follows the language of the exercise, its most used symbols first.
- `code_edit`: tabs Kode and Hasil with a 2 px action underline; from 640 px both sides show and the tabs go away. The preview is 240 px tall and white in both themes, like a browser page. Each check is a row with a check or cross icon in success or error and ink text. The console is a tileEmpty field, at most 160 px tall, shown only when it has lines.
- Dialogs (`confirm` in `lib/widgets/confirm.dart`): surface, radius 20, no elevation, two text buttons. They grow out of the button that asked. `ConfirmLeave` asks before leaving something unfinished and names what that does; no pleading.
- Report sheet (`lib/widgets/report_sheet.dart`): bottom sheet on surface, radius 20 on the top corners, no elevation, max 720 wide, above the keyboard. Title and close button, four radio rows, one optional text field, one full-width button. What went wrong shows in the error colour right above the button; the thanks replaces the form.
- Explain step with a result: under the code sample a "Hasilnya" label and the same white preview as the editor (`SandboxPreview`, `lib/widgets/sandbox_preview.dart`), 200 px tall. CSS and JavaScript samples come with the HTML they work on, each under its language's name (also above the editor or the blanks). A script without HTML shows its console in place of the page.
- Mini project: the class's last lesson, one `code_edit` step that lists "Yang harus ada" before the first check, so the goals are known while writing.
- Built-in lesson pictures (cat, coffee, profile) are flat shapes with no text, drawn in `assets/sandbox/harness.js`. They belong to the learner's page, not to the app's palette.
- Text buttons: radius 12, min 48, action colour (ink in dark).
- Text fields: surface fill, radius 12, visible label, 1 px inkMuted border, 2 px action border while focused. Errors sit under the field in error colour and turn the border the same colour.
- Sign-in (`lib/screens/auth_screen.dart`): full screen with a close button; one field and one full-width button per step (address, then code). While a request runs the button is disabled and its label says so. "Kirim ulang" shows the seconds left before it can be used. A text button switches between the code and a password; the password can be shown (`PasswordField`). One muted line says Google and others come later.
- Profil (`lib/screens/profile_screen.dart`), the last tab: the photo (112) centred with the gear at the top right, the name (24), the role (16), the description in inkMuted, up to four 48 px stickers, and the small button "Ubah profil". Then the groups Pencapaian (three rows: icon, name, value in 24) and Roadmap, the classes as a `CardGrid`, and the study calendar. What was not filled in is left out, except the name ("Belum ada nama", muted). No email anywhere on it.
- Ubah profil (`lib/screens/profile_edit_screen.dart`): one form with one "Simpan" at the bottom, disabled while nothing changed; leaving with changes asks first. A chosen sticker has a 2 px ink border and a check. With four chosen the others fade and can't be tapped.
- Pengaturan (`lib/screens/settings_screen.dart`), behind the gear: Akun, Belajar, Tampilan and Visibilitas in one group, each with an icon and a summary of what is set. The email shows only inside Akun. Each opens a full-screen `SettingsPage` with a back arrow beside its title. Controls sit on that page; there is no third layer. At most one explaining sentence per setting.
- Akun, top to bottom: email (title, one status sentence, then the sign-in button, or two small buttons "Ganti email" and "Atur password"), "Verifikasi dua langkah (2FA)" and "Nomor HP" as rows reading "Segera hadir", then "Keluar" as a full-width danger button, which asks first. Small buttons (`smallButton`): text 13, 36 high, 48 to the touch. Sync status is plain text, with no icon or colour.
- Visibilitas (`lib/screens/settings_visibility_screen.dart`): the switch "Akun privat" with one note, then the people blocked in the forum, each with "Buka blokir". Without an account or a forum name it says what to do first. A private profile seen by others is the photo, the name and "Akun ini privat."
- Beranda header: "Kodelima", or "Halo, Rani" once a name is set (at most two lines).
- Streak icon (20 px, in the Streak box on Beranda): a flame in `flame` while the streak lives, a snowflake in `ice` when a freeze covered the last day (until today's goal is met), a grey flame otherwise. The words under the number always say what the icon means, and never that something was missed.
- Beranda (`lib/screens/home_screen.dart`) fits an ordinary phone (360 x 750 between its own bars) without scrolling at the normal text size; `home_screen_test.dart` holds that. Order, 12 apart: the class being studied with its bar, the next lesson and the full-width main button; Target and Streak side by side (name 13, number 24, note 13); "Minggu ini" with the lessons and XP of this week; one line of news (a double XP to start, else a box to open, else a new class; left out when there is none); shortcuts Ulangi, Toko, Jalur (icon 24 over a 13 px name). Above 1.5 times the text size Target and Streak stand below each other. Target opens Pengaturan > Belajar, Streak and the week open the calendar in Profil.
- `WeekTiles` (`lib/widgets/week_tiles.dart`): seven tiles, Monday first, gap 4, max 360 wide, short day names above (today's in ink, weight 600; they don't grow with the text size). Reached: the finished tile. Today still open: the next outline. Covered by a streak freeze: an empty tile with an inkMuted shield; the Streak box says "Dijaga pelindung". Missed and coming days look the same, so nothing scolds.
- Lesson summary (`lib/screens/lesson_done_screen.dart`): before the goal is met, "Pelajaran selesai!" with the goal line and "Pelajaran berikutnya" as the filled button. Once met, "Cukup untuk hari ini!" with the streak; "Balik ke beranda" becomes the filled button and "Satu lagi" the text button. A broken streak gets no message.
- `RowGroup` (`lib/widgets/row_group.dart`; look chosen by the owner, 2026-12-26): every list of settings, stickers, boxes and lessons. Surface rows 2 px apart, radius 16 around the whole and 4 between the rows. The group's name stands above on the ground (16, weight 500, inkMuted), explanations below it on the ground. `GroupRow`: picture or icon, name (16), muted note, chevron; `GroupBox` holds anything else. Groups are 24 apart.
- `PillSwitch` (`lib/widgets/pill_switch.dart`; same source): a surface capsule with a tileEmpty line and, 3 px inside it, a tileEmpty capsule with an inkMuted line behind the chosen name, which slides over in 250 ms. Chosen in ink, the others in inkMuted. Used for Hadiah/Toko and the daily goal.
- Goal group (Belajar): the question and a `PillSwitch` 1 to 5, and below it the note about streak freezes, called "pelindung streak" in the app.
- Popups: `showNews` (`lib/widgets/news_dialog.dart`) opens over the lesson summary with everything the lesson brought besides XP and keping (a level, a streak, a badge), all in one dialog with one "Oke". After a purchase, `confirm` with a picture asks "Pakai" or "Nanti". Never during a lesson, never two in a row, and never for something the learner did not just do.
- Class result (`lib/screens/class_done_screen.dart`): the summary of the lesson that finishes a class has one button, "Lihat hasil kelas", which leads here. The class badge at 112, "Kelas ... selesai!", then one group with the XP and keping of the whole class, its badges and the level now. A guest gets no keping row. Buttons as on the lesson summary, with "Buka kotak hadiah" first while the box is closed.
- Reward screen (`lib/screens/reward_screen.dart`): close button, the box centred at the top, then left-aligned title, body and actions. `RewardBox` is a 100 px tile in a 200 px square with four triangular flaps (sage and ochre) over the sticker. A locked box looks the same closed; the text says what is missing. Closed box: "Buka kotak" is the filled button. Open box: "Pakai tema ini", until the theme is in use.
- Jalur (`lib/screens/path_screen.dart`): the roadmap name with the text button "Ganti roadmap" on its right, its description, then numbered parts ("1. Dasar web", 18, no card) with one full-width `ClassCard` per class. `RoadStop` (`lib/widgets/road_stop.dart`) draws the road left of the cards: a filled stop once finished, a terracotta ring on the current class, an empty ring ahead. The line below a class fills with tileSage as far as its lessons are done, or whole with "Lulus ujian" once its exam is passed. A class that still waits is muted with a lock. Before the first choice, or while changing, one card per roadmap (`RoadmapPicker`): the chosen one has the terracotta outline and "Dipilih", one still to come is muted with "Segera hadir".
- Exam (`lib/screens/exam_screen.dart`): looks like a lesson, with "Soal 3 dari 10" over the question and "Jawab" as the button. Nothing shows right or wrong before the end. The result names the score first; when not passed it lists the lessons to look at, without scolding.
- Kelas (`lib/screens/classes_screen.dart`): the search field, a capsule in the colours of `PillSwitch` (2 px action line while typing), is the focal point, then a `CardGrid` of `ClassCard`s (`lib/widgets/class_card.dart`): icon on a 56 px tileEmpty field, name 16 in weight 600, progress or size 13; two per row on a phone, one with large text, up to four on a wide screen. An announced class is muted; its page has the description and "Segera hadir". No match: a sentence naming the search, and a text button back to all classes.
- Stickers (`StickerPainter`): one tile pattern per chapter in the three pigments (tag brackets, layered colours, an on/off tile). Shown in Koleksi and on the reward screen. The "Kotak hadiah" card is the last card of a chapter.
- Streak stickers (`StreakStickerPainter`): seven dots, a crescent, a ten by ten check, for streaks of 7, 30 and 100 days. Same three pigments as the chapter stickers.
- Koleksi (`lib/screens/rewards_screen.dart`): the balance at the top right and a `PillSwitch`, Hadiah and Toko. Both stay in place while the part below slides sideways in 250 ms, like the tabs of the bottom nav. Only a tap switches them; a swipe goes to the next tab of the app. Guests get no balance. A build without an account server gets no switch, only Hadiah.
- Keping (`Coins`, `lib/widgets/coin.dart`): a terracotta tile on its corner with an ochre one inside, as tall as the number beside it. Never without a number.
- Toko (`lib/screens/shop_section.dart`): cards in two columns under Stiker, Tema editor and Bingkai foto. A card opens a panel from the bottom (`showAppSheet`) with a large preview, what is left after buying, and one main button. Too few keping: a sentence with the number missing and no button. Never an offer to get more.
- Shop stickers (`ShopStickerPainter`) are pictures (waves, leaf, lighthouse, sun) where the earned ones are patterns, in the same pigments. Frames (`FramePainter`) are a ring of 13% on each side, taken from the photo, so the whole keeps its size.
- Hadiah, inside Koleksi: the level, Streak and Kotak kelas as groups, 24 apart. The level group has an 8 px tileSage bar and a row that leads to Stiker. Rows carry a 40 px tile: the sticker once earned, an empty outlined tile before that. A chevron only on rows that open something. A sticker row whose double XP is ready has its filled button under the note, so large text keeps its width.
- Stiker (`lib/screens/stickers_screen.dart`): the profile photo on top, then one `RowGroup` per rarity with how many are open. Each row is a 48 px `StickerTile` in a 2 px frame, the name, and what opens it. The frame follows the rarity (inkMuted, tileSage, ice, terracotta, tileOchre) and the heading names it, so colour is never the only sign. Not opened: a lock on an empty tile and a muted name. Tapping an open one makes it the photo (success check), tapping again takes it off.
- Class stickers (`ClassStickerPainter`): a finished class is a patterned tile with its short name in onAction on an action band; a mini project is a small picture of the page that was made. Own drawings in the same pigments, never the official logos.
- Tier stickers (`TierStickerPainter`): two fitting pieces, a weave, a brick wall, nested arches. Same three pigments.
- Profile photo (`ProfilePhoto`): a sticker cut to a circle (a person icon until one is chosen): 28 px as the last tab of the bottom nav, 112 px in Profil, 48 px in Ubah profil, 64 px in Stiker.
- `StudyCalendar` (`lib/widgets/study_calendar.dart`): one month, Monday first, days 48 high and at least 44 wide on a 360 phone; numbers don't grow with the text size. A day with a finished lesson is filled with success and can be tapped, which lists its lessons with their icons under the month; the picked day has a 2 px ink border around it. Today without a lesson has the terracotta outline. Every other day is plain, so nothing scolds.
- Editor themes (`Reward` in `lib/logic/rewards.dart`): four colours each, the same in light and dark mode. They colour the code editor only, never lesson samples or the rest of the screen. Contrast is tested with the palettes.
- Reminder group (Belajar): one switch row, off by default; when on, a second row "Ganti jam" with the time. A refused permission gets a muted sentence, not an error colour. A row with a switch does not shrink: the switch itself is the answer to the touch. Switch and time picker use action for the picked part and tileEmpty for the rest, flat, radius 12.
- App theme (Tampilan): three cards side by side, Ikut HP, Terang, Gelap, each with a miniature Beranda in that palette (half and half for the phone's own). The chosen one has a 2 px action border and a check. It changes at once, while a picture of the old colours fades out in 250 ms (`ThemeFade`). The colours themselves are never blended: that rebuilds every screen in each frame.
- Editor themes (Tampilan): radio rows, "Bawaan" first, each with an `EditorSample` swatch. Before the first box it is one sentence that says where themes come from.
- Forum (`lib/screens/forum_screen.dart`): one full-screen page with a `PillSwitch`, Chat, Tanya, Project. Chat: own `Bubble`s on the right in tileEmpty, others on the left in surface with a 40 px photo; tapping one opens a panel with its options. Questions and projects are full-width cards; a project shows its page in a small preview. The write box stays at the bottom. `ForumGate` comes first for whoever has not joined: the rules, an age check, and a name, on one page. Loading, empty and offline each have their own sentence.
- Asking from a lesson: the forum icon in the lesson's top bar (an icon, because two words do not fit beside the progress bar with large text) opens a full page with the question field, the lesson as a row, and a switch for the code. The question's page shows the lesson as a row that opens it.
- A question's photo (`lib/widgets/forum_photo.dart`): one row "Tambah foto" under the question field, with the reminder about faces and private data as its note. Once picked, the photo takes the row's place with a cross to take it off. On the question's page it is at most 320 px high with 12 px corners; a tap shows it on the whole screen, to zoom in.
- Someone else's profile (`lib/screens/forum_member_screen.dart`): the head and Pencapaian of Profil (`lib/widgets/profile_parts.dart`) and the classes they started. No calendar, roadmap or gear. It opens from the photo in chat, from the first row of a question's page, and from the options of a text.
- Forum icon (Beranda, top right): outlined speech bubbles with an 8 px terracotta dot when there is a new reply; the row "Ada balasan baru di forum" says the same in words.
- `AppShell` (`lib/widgets/app_shell.dart`): bottom nav Beranda, Kelas, Jalur, Koleksi, Profil, the last one shown as the learner's photo. Its top corners are rounded and it spans the screen. Icons only, outlined; a 64 by 32 tileEmpty capsule slides to the open tab and sits behind its filled icon, with the name under it (not enlarged with the text size and hidden below 360, so a name never breaks in two), and screen readers hear every name. In the phone app the tabs sit side by side (`SwipeTabs`): all are laid out at the start, so the first visit is smooth; they follow a swipe, and a nav tap slides there in 250 ms (jumps under reduce-motion). The web has no swipe yet. Lesson, project, reward, auth and settings category screens are full screen.

## Icons in lessons and classes

Material Icons outlined, already bundled. The name is written in the content (`icon` in a lesson, a class or `soon`) and must be in `_icons` in `lib/logic/content.dart`; loading fails otherwise. Pick what the lesson shows: a browser page for "Apa itu HTML", angle brackets for tags, a T for headings. Never a generic star, spark or bolt. Mini projects always use the tools icon, reward boxes the gift.

## Rules

- Three tile pigments plus ink on a screen, nothing else, except inside an editor theme and its swatch, the streak icon, the rare frame in Stiker and the "Keluar" button.
- One focal point per screen; on Beranda it is the main button in the first box, the only filled one there.
- No eyebrow label above a heading.
- The daily goal has a fixed capacity; when full the app says "cukup untuk hari ini".
- No logo or mascot until the owner provides one; the name is set as text.
