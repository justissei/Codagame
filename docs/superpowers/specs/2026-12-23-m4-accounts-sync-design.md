# M4: accounts and progress sync

Status: design approved by the owner on 2026-12-23.

## Intent

A learner who finishes a lesson on the phone sees it finished on the web, and never loses progress made before signing in. Many learners have weak signal, so the network must never stand between them and a lesson.

## Goals

- Sign in with a code sent by email. No password.
- Progress is saved on the device first and sent when there is a connection.
- Guest progress is merged into the account at sign-in. Nothing is overwritten.
- User A cannot read or change user B's rows. This is tested.

## Non-goals

- Streak, freeze, daily goal, reminder, display name (M5). Error reports (M6).
- Deleting an account, changing email, other sign-in methods, live updates between open devices.
- Links in the email. The app reads codes only.

## What the learner sees

```
/auth                      /auth, after sending
+----------------------+   +----------------------+
| x                    |   | x                    |
| Masuk                |   | Cek emailmu          |
| Biar progresmu ikut  |   | Kodenya dikirim ke   |
| ke HP dan komputer.  |   | nama@email.com       |
| Email                |   | Kode dari email      |
| [                  ] |   | [                  ] |
| [    Kirim kode    ] |   | [       Masuk      ] |
|                      |   | Kirim ulang (60)     |
|                      |   | Ganti email          |
+----------------------+   +----------------------+
```

- **Pengaturan**, guest: a panel with one line on why and a "Masuk" button. Signed in: the email, the sync state ("Semua progres tersimpan" or "2 pelajaran belum terkirim") and "Keluar".
- **Pelajaran selesai**, guest: one quiet line with a "Masuk" text button. The main button stays "Pelajaran berikutnya". Never a pop-up (CLAUDE.md section 5).
- **From the second chapter on** a lesson needs an account (CLAUDE.md section 6). Beranda then shows "Masuk untuk lanjut", and a direct link to such a lesson opens `/auth`. After signing in the learner lands on that lesson. Only the first chapter has lessons today, so this shows from M7.
- **Keluar** first tries to send what is waiting. If something cannot be sent, a dialog says how many lessons would be lost and offers "Batal" and "Tetap keluar". Signing out removes that account's progress from the device.
- Errors sit next to the field in plain words: wrong or expired code, no connection, too many tries.

## Data

Two tables from CLAUDE.md section 10, `profiles` and `lesson_progress`, with the columns written there. The other four tables come with the milestone that uses them, so their rules can still change without rewriting a live migration.

- Row Level Security on both. Policies use `to authenticated` plus `(select auth.uid()) = user_id` (`id` for `profiles`).
- `profiles`: select, insert and update own row. `lesson_progress`: select and insert own rows. No update and no delete: a finished lesson stays finished.
- Privileges are granted explicitly, because new Supabase projects no longer expose tables by themselves. `anon` gets nothing.
- Limits: `lesson_id` matches `^[a-z0-9-]+/[a-z0-9-]+$` and is at most 100 characters, `xp` is 0 to 1000, `daily_goal_lessons` 1 to 20, `display_name` at most 50 characters.
- The app creates the `profiles` row itself on the first sync. No trigger, so no function that bypasses Row Level Security.

## Sync rules

- The device file holds lesson id, finish time, and whether it was sent, plus the account it belongs to (`owner`, null for a guest).
- A sync sends what is waiting, then reads all rows of the account and adds the missing ones. The result is the union of both sides.
- If two devices finished the same lesson, the first row the server got stays.
- Sync runs at app start, after sign-in, after a finished lesson, and when the app comes back to the front. A failed sync is silent apart from the line in Pengaturan, and is tried again at the next of those moments.
- Old progress (`completed_lessons_v1`, ids only) is converted once. Its finish time becomes the time of conversion.
- If the session ends by itself, progress stays on the device under its owner. Pengaturan asks the learner to sign in again, and lessons stay open.
- If a different account signs in on a device that holds another account's progress, that progress is replaced. When some of it was never sent, the same warning dialog comes first, and "Batal" cancels the sign-in.

## Constraints

- Without `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` the app runs as today: guest only, no sign-in buttons, no locked chapters. A Supabase outage must never block app start.
- The keys come from `.env` through `--dart-define-from-file`. The secret key is never used in the app, in the repo or in tests.
- The owner's other Supabase project is never touched.
- The release Android manifest needs the `INTERNET` permission. Only debug and profile builds have it now.

## Approaches

| Question | Chosen | Rejected |
|---|---|---|
| Where progress lives | device first, sent later | reading straight from Supabase: stalls on weak signal. A sync library: too much for one small table |
| Sign-in | code by email | magic link: opens the browser, not the app, and needs deep links on Android |
| Library | `supabase_flutter` 2.x, named in CLAUDE.md | 3.0: still a prerelease on 2026-12-23 |
| Row Level Security tests | SQL inside a transaction that is rolled back, plus two real test users over the public API | local Supabase: needs Docker, which this laptop does not have and has little memory for |

## Builder's calls

- Code length is not fixed in the app (6 to 10 digits), because it is a project setting.
- The email address waiting for a code is remembered for one hour. Android may close the app while the learner reads the email.
- Session detection from the address bar is off, so the library cannot interfere with the app's `#` routes.
- An unreadable progress file is set aside under another key and the app starts empty instead of crashing.
- Database region is Seoul, as the owner created it. A connection took about 0.16 s from the owner's laptop.
