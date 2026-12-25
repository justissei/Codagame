# CLAUDE.md — Aplikasi belajar fullstack dari nol (MVP)

Brief ini untuk Claude Code. Taruh di root repo sebagai `CLAUDE.md`, lalu minta Claude mengerjakan milestone satu per satu (mulai dari M0). Semua teks yang dilihat pengguna memakai bahasa Indonesia santai. Kode, nama file, dan identifier memakai bahasa Inggris.

## 1. Tujuan

Aplikasi yang mengajari orang dari nol sampai bisa membangun web sendiri, dimulai dari HTML, CSS, dan JavaScript dasar. Aplikasi ini harus seru, singkat per sesi, dan jalan di HP Android. MVP berhasil kalau:

- Pemilik proyek sendiri menyelesaikan bab HTML (dia pernah macet di HTML selama 2 tahun karena bosan).
- 10 penguji memakainya selama 2 minggu, dan sebagian masih kembali setelah 7 hari.

**Fokus aplikasi Android (keputusan pemilik, 2026-12-24).** Versi web aplikasi tidak dilanjutkan. Kode web yang sudah ada dibekukan: jangan dihapus, jangan ditambah fitur, dan tidak perlu dicek di browser. Web nanti cuma landing page yang mengarahkan orang ke aplikasi dan jadi tempat download APK selama belum ada di Play Store (M8). Panel admin belum dibuat, karena dashboard Supabase sudah cukup.

## 2. Pengguna

- Pemula total berbahasa Indonesia, banyak yang hanya punya HP (menurut BPS 2024, cuma 18,52% rumah tangga punya komputer).
- Orang yang pernah beli kelas online tapi berhenti karena bosan.
- Belajar 3 sampai 5 menit sekali duduk, di HP.

## 3. Cara pemilik proyek bekerja

- Dia membangun dari laptop Linux (CachyOS, Claude Code CLI). Semua urusan kode diserahkan ke Claude; dia sendiri belajar HTML, CSS, dan JavaScript lewat aplikasi ini.
- Tidak ada Mac. Jangan memakai langkah yang butuh Xcode atau Mac.
- Uji Android di HP sendiri lewat `flutter run` dari laptop (kabel USB atau wireless debugging), dengan hot reload.
- Jaga perintah tetap sederhana dan tulis di README cara menjalankan semuanya dari Linux.

## 4. Stack

- **Aplikasi:** Flutter (channel stable terbaru) dan Dart, navigasi dengan go_router. Targetnya Android; iOS menyusul di luar MVP dengan kode yang sama.
- **Backend:** Supabase (Auth, Postgres, Row Level Security) lewat `supabase_flutter`. Paket gratis.
- **Landing page:** HTML dan CSS biasa, terpisah dari kode Flutter, di Vercel.
- **Build Android:** `flutter build apk` di laptop, hanya untuk build percobaan di MVP.
- **Validasi data:** kelas model Dart dengan `fromJson` yang menolak data salah format (field hilang, tipe salah, nilai di luar batas), untuk konten dan data dari Supabase.
- **Tes:** `flutter_test`. Logika murni (streak, pengecekan jawaban, skema) wajib dites.
- **Lint dan format:** `flutter analyze` (aturan `flutter_lints` plus mode ketat) dan `dart format`.
- Jangan menambah layanan berbayar atau library besar tanpa bertanya ke pemilik proyek dulu.

## 5. Aturan main (wajib, berlaku sejak MVP)

Aturan ini menjawab keluhan pengguna terhadap aplikasi belajar lain.

1. **Iklan cuma kalau pengguna yang minta.** Iklan hanya boleh berupa video yang ditonton atas kemauan sendiri untuk mendapat 5 atau 10 keping (mata uang di aplikasi), dan jumlahnya disebut sebelum diputar. Tidak ada banner, iklan yang muncul sendiri, atau iklan di dalam pelajaran. Semua pelajaran dasar tetap bisa diselesaikan tanpa menonton iklan. Keping tidak dijual pakai uang asli. Tidak ada pop-up minta beli atau minta rating di tengah pelajaran. (Diubah pemilik, 2026-12-25; sebelumnya tanpa iklan sama sekali.)
2. **Tanpa batas pelajaran harian.** Pengguna boleh belajar sebanyak apa pun.
3. **Jalur dasar gratis penuh** (HTML, CSS, JavaScript dasar), dengan semua jenis latihannya. MVP tidak punya pembayaran.
4. **Jawaban kode dicek dengan menjalankan kode**, bukan mencocokkan teks persis.
5. **Petunjuk bertahap gratis** di tiap soal (1 sampai 3 petunjuk).
6. **Tombol lapor salah** di tiap soal.
7. **Progres ikut ke akun**, jadi tidak hilang saat ganti HP.
8. **Kebiasaan sehat, bukan candu:** ada titik selesai yang jelas saat target harian tercapai (layar "cukup untuk hari ini"), tanpa feed atau autoplay pelajaran tanpa ujung, tanpa notifikasi yang bikin merasa bersalah, tanpa hadiah acak yang bisa dibeli. Ukur sukses dari pelajaran selesai, bukan dari menit di aplikasi.

## 6. Fitur MVP

- Peta jalur: 3 bab (HTML dasar, CSS dasar, JavaScript dasar), sekitar 30 pelajaran berdurasi 3 sampai 5 menit, satu konsep per pelajaran.
- Mini proyek di akhir tiap bab: halaman profil (HTML), landing page (CSS), to-do list (JavaScript). Semuanya bisa dikerjakan di HP.
- Pemutar pelajaran dengan 4 jenis latihan (lihat bagian 8).
- Editor kode yang enak di HP: baris tombol simbol di atas keyboard (`< > / { } ( ) ; = " ' :`) dan preview langsung.
- Login dengan email (kode OTP atau magic link Supabase). Pengguna bisa mencoba bab pertama tanpa login; progres disimpan lokal lalu digabung saat login.
- Sinkron progres antar HP lewat akun.
- XP per pelajaran, streak harian, streak freeze, target harian.
- Kotak hadiah setelah menyelesaikan bab: isinya kosmetik (tema editor, stiker) dan tidak bisa dibeli.
- Satu pengingat harian lokal di jam pilihan pengguna (Android dan iOS lewat flutter_local_notifications). Mati secara bawaan, pengguna menyalakan sendiri.
- Pelajaran dibundel di aplikasi, jadi bisa dipakai saat sinyal jelek. Progres yang belum terkirim diantre lalu dikirim saat online.

## 7. Konten pelajaran

- **Semua konten harus orisinal.** Jangan menyalin judul, teks, soal, atau urutan persis dari kelas online berbayar milik pemilik proyek atau sumber lain. Urutan topik disusun sendiri dari roadmap fullstack umum. Ide dan urutan umum (HTML, lalu CSS, lalu JavaScript) boleh; kata-kata dan soal harus ditulis baru.
- Konten disimpan sebagai file di `content/` dan divalidasi oleh model Dart (`fromJson`) saat tes dan saat aplikasi memuatnya.
- Konten boleh ditulis Claude, tapi tiap pelajaran harus lolos daftar cek: satu konsep, maksimal 5 menit, contoh kode benar dan sudah dijalankan, petunjuk tidak langsung membocorkan jawaban, bahasa santai dan jelas.
- Struktur file:

```
content/
  path.json                 # urutan bab dan pelajaran
  html-basics/
    chapter.json            # judul, deskripsi, mini proyek
    01-what-is-html.json
    ...
```

- Skema pelajaran (garis besar):

```ts
type Lesson = {
  id: string;               // "html-basics/01-what-is-html"
  title: string;
  minutes: number;          // 3–5
  xp: number;
  steps: Step[];            // penjelasan singkat dan latihan bergantian
};

type Step =
  | { kind: "explain"; markdown: string; code?: string }
  | Exercise;

type Exercise = {
  id: string;
  kind: "multiple_choice" | "parsons" | "fill_blank" | "code_edit";
  prompt: string;
  hints: string[];          // 1–3, bertahap
  // field khusus tiap jenis, lihat bagian 8
};
```

## 8. Jenis latihan dan cara mengecek jawaban

| Jenis | Di layar | Cara cek |
|---|---|---|
| `multiple_choice` | Ketuk satu pilihan | Bandingkan id pilihan dengan `answerId` |
| `parsons` | Susun baris kode yang diacak (seret atau ketuk berurutan) | Bandingkan urutan id baris dengan `solutions` (boleh lebih dari satu urutan benar). Baris pengecoh opsional |
| `fill_blank` | Ketuk token untuk mengisi bagian kosong | Kode hasil isian dijalankan di sandbox dan dicek dengan `checks`. Kalau soalnya bukan kode, bandingkan dengan `accepted` |
| `code_edit` | Edit kode di editor, lihat preview langsung | Jalankan di sandbox, lalu jalankan `checks` |

Jenis `checks` yang didukung di MVP:

- **HTML/CSS:** `selectorExists` (misalnya ada `h1`), `textContains`, `attributeEquals`, `computedStyleEquals` (misalnya `color` pada `h1`), `elementCount`, `tagsClosed` (tiap tag yang butuh penutup punya penutup yang cocok; browser diam-diam membetulkan tag yang salah, jadi check lain tidak bisa melihatnya).
- **JavaScript:** `consoleOutputEquals`, `functionReturns` (panggil fungsi pengguna dengan argumen tertentu dan bandingkan hasilnya), `noErrors`.

Setiap check punya pesan gagal yang ramah, misalnya "Belum ada judul `h1` di halamanmu".

Jangan pernah menilai kode dengan mencocokkan teks persis. Spasi, tanda kutip, dan urutan atribut yang berbeda harus tetap lolos selama hasilnya benar.

## 9. Sandbox dan preview

- **Web (dibekukan):** `<iframe sandbox="allow-scripts" srcdoc="...">` tanpa `allow-same-origin`. Kode pengguna dan harness pengecek disuntik ke `srcdoc`. Hasil dikirim ke aplikasi lewat `postMessage`.
- **Web Flutter (dibekukan):** iframe itu ditampilkan lewat `HtmlElementView` dan `package:web`.
- **Android dan iOS:** `webview_flutter` dengan HTML harness yang sama, hasil lewat `JavaScriptChannel`.
- Content-Security-Policy di dalam sandbox: tanpa akses jaringan (`default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:`).
- Batas waktu 2 detik. Kalau tidak ada balasan (misalnya loop tanpa akhir), muat ulang sandbox dan tampilkan pesan "Kodemu kelamaan jalan, mungkin ada loop yang nggak berhenti".
- Satu file harness bersama (`assets/sandbox/harness.js`, JavaScript biasa karena berjalan di dalam sandbox) yang dipakai web dan native, supaya hasil cek selalu sama. Semua jenis `checks` diimplementasikan di dalamnya.
- Tangkap `console.log` dan error, tampilkan di panel konsol di bawah preview.

## 10. Data (Supabase)

```sql
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text,
  timezone text not null default 'Asia/Jakarta',
  daily_goal_lessons int not null default 1,
  reminder_time time,              -- null = pengingat mati
  created_at timestamptz default now()
);

create table lesson_progress (
  user_id uuid references profiles on delete cascade,
  lesson_id text not null,
  completed_at timestamptz not null,
  xp int not null,
  primary key (user_id, lesson_id)
);

create table activity_days (
  user_id uuid references profiles on delete cascade,
  day date not null,               -- tanggal lokal pengguna
  lessons_done int not null default 0,
  freeze_used boolean not null default false,
  primary key (user_id, day)
);

create table streak_freezes (
  user_id uuid primary key references profiles on delete cascade,
  available int not null default 0 check (available between 0 and 2)
);

create table rewards (
  user_id uuid references profiles on delete cascade,
  reward_id text not null,
  earned_at timestamptz default now(),
  primary key (user_id, reward_id)
);

create table error_reports (
  id bigint generated always as identity primary key,
  user_id uuid references profiles on delete set null,
  lesson_id text not null,
  exercise_id text not null,
  message text,
  created_at timestamptz default now()
);
```

- Row Level Security menyala di semua tabel. Pengguna hanya bisa membaca dan menulis barisnya sendiri. `error_reports` hanya bisa ditambah, tidak bisa dibaca pengguna.
- Simpan migrasi di `supabase/migrations/`. Kunci dan URL lewat environment variable, jangan pernah di-commit.

### Aturan streak dan XP

- Satu hari dihitung aktif kalau pengguna menyelesaikan minimal `daily_goal_lessons` pelajaran pada tanggal lokalnya.
- Streak = jumlah hari aktif berturut-turut sampai hari ini atau kemarin.
- Satu hari bolong otomatis ditutup freeze kalau ada. Pengguna mendapat 1 freeze tiap 7 hari aktif, maksimal menyimpan 2.
- Logika streak ditulis sebagai fungsi murni di `lib/logic/streak.dart` dan dites (termasuk ganti zona waktu dan pergantian bulan).

## 11. Layar

| Rute | Isi |
|---|---|
| `/` | Beranda: lanjutkan pelajaran berikutnya (satu ketukan), streak, XP, progress bar bab |
| `/path` | Peta jalur: bab, pelajaran, status selesai, mini proyek |
| `/lesson/[id]` | Pemutar pelajaran: langkah demi langkah, latihan, petunjuk, tombol lapor salah |
| `/lesson/[id]/done` | Ringkasan: XP, streak, tombol "satu lagi" atau "cukup untuk hari ini" kalau target harian tercapai |
| `/project/[chapterId]` | Mini proyek: editor penuh, preview, daftar check |
| `/reward/[chapterId]` | Buka kotak hadiah setelah bab selesai |
| `/auth` | Masuk dengan email |
| `/settings` | Nama, target harian, pengingat (nyala/mati, jam), keluar |

Tata letak harus enak dipakai satu tangan di HP (target sentuh minimal 44 px). Di layar lebar seperti tablet, konten di tengah dengan lebar maksimal sekitar 720 px.

## 12. Struktur proyek

```
lib/
  main.dart               # titik masuk aplikasi
  router.dart             # rute go_router (bagian 11)
  screens/                # satu file per layar di bagian 11
  widgets/                # UI umum: tombol, progress bar, baris simbol, editor kode
  exercises/              # satu widget per jenis latihan
  sandbox/                # tampilan sandbox web (iframe) dan native (webview)
  logic/                  # streak.dart, xp.dart, content.dart (loader + model), sync.dart
  store/                  # state lokal dan antrean sinkron
  supabase/               # client dan model
  theme/                  # warna, jarak, target sentuh 44 px
content/                  # pelajaran (bagian 7), didaftarkan sebagai aset di pubspec.yaml
assets/                   # ikon, gambar, sandbox/harness.js
android/ web/             # folder platform buatan Flutter (web dibekukan; iOS ditambah nanti, di luar MVP)
supabase/migrations/
supabase/tests/           # tes RLS
test/                     # cermin lib/: logic/, screens/, content/
docs/superpowers/specs/   # dokumen desain
.claude/skills/           # skill wajib (lihat "Skill wajib")
CLAUDE.md PROGRESS.md DECISIONS.md DESIGN.md README.md .env.example
pubspec.yaml analysis_options.yaml
```

Aturan nama: file Dart `snake_case.dart` (aturan Dart), kelas `PascalCase`, konten `kebab-case` dengan awalan angka (`01-what-is-html.json`). Folder kosong diberi `.gitkeep`.

## 13. Milestone

Kerjakan berurutan. Tiap milestone selesai kalau semua cek lolos dan `flutter test` hijau. Buat commit kecil dan jelaskan cara mencobanya di HP.

| # | Isi | Cek selesai |
|---|---|---|
| M0 | Repo, Flutter + go_router, analisis ketat, format, tes, README cara jalan dari Linux | `flutter run` jalan di HP Android (dari laptop) dan di Chrome; `flutter test` dan `flutter analyze` lolos |
| M1 | Model konten Dart, loader, 3 pelajaran contoh, pemutar pelajaran dengan langkah `explain` dan `multiple_choice` | Pelajaran contoh bisa diselesaikan dari awal sampai layar ringkasan di HP dan web; konten yang salah format bikin tes gagal |
| M2 | Latihan `parsons` dan `fill_blank` (token ketuk), petunjuk bertahap | Bisa dikerjakan hanya dengan ketukan di HP; urutan alternatif yang benar ikut diterima |
| M3 | Sandbox web dan native, harness bersama, `code_edit` dengan preview langsung, panel konsol, semua jenis `checks` | Kode benar dengan spasi atau tanda kutip berbeda tetap lolos; loop tanpa akhir berhenti setelah 2 detik dengan pesan ramah; tidak ada request jaringan dari sandbox |
| M4 | Supabase: migrasi, RLS, login email, sinkron progres, progres tamu digabung saat login, antrean offline | Selesai pelajaran di satu perangkat lalu terlihat selesai di perangkat lain; pengguna A tidak bisa membaca data pengguna B (dites) |
| M5 | XP, streak, freeze, target harian, layar "cukup untuk hari ini", kotak hadiah bab, pengingat lokal opsional | Tes `streak.dart` lolos untuk zona waktu dan pergantian bulan; tidak ada notifikasi tanpa izin pengguna |
| M6 | Tombol lapor salah, editor HP dengan baris simbol, rapikan tampilan HP | Laporan masuk ke `error_reports`; editor nyaman dipakai di HP |
| M7 | Konten lengkap: 3 bab, sekitar 30 pelajaran, 3 mini proyek, semua orisinal dan lolos daftar cek | Semua pelajaran lolos validasi skema; tiap `code_edit` punya contoh jawaban benar yang lolos `checks` di tes |
| M8 | Rilis percobaan: APK dari `flutter build apk`, dan landing page (HTML dan CSS biasa) di Vercel dengan tombol download APK | Landing page bisa dibuka lewat link Vercel; APK yang di-download dari situ terpasang di HP pemilik proyek |

## 14. Di luar MVP (jangan dikerjakan dulu)

- Rilis iOS dan App Store (butuh Apple Developer Program US$99 per tahun), rilis publik Play Store (butuh closed test 12 penguji selama 14 hari).
- Versi web aplikasi (kodenya dibekukan) dan panel admin.
- Pembayaran, langganan, dan jalur berbayar.
- Tutor AI untuk menjelaskan error.
- Autocomplete di editor.
- Portofolio proyek dengan link publik.
- Pilihan 3 sampai 4 proyek bercerita (toko online kecil, aplikasi resep, kasir warung, blog pribadi) dengan materi yang sama, plus mode bebas setelah lulus satu proyek. Catatan: ini pendapat yang belum dites ke pengguna.
- Cerita "developer magang di startup fiktif" dengan tiket dari klien.
- Grup belajar dan fitur sosial.
- Pelajaran JavaScript lanjut, React, backend Node, dan database.
- Iklan untuk keping (aturan main nomor 1): baru setelah aplikasi ada di Play Store, dan rancangannya disetujui pemilik dulu.

## 15. Cara kerja dengan Claude Code

- Kerjakan satu milestone per sesi. Sebelum menulis kode, tunjukkan rencana singkat.
- Jangan commit rahasia. Pakai `.env` dan `.env.example`.
- Jangan membuat akun, mengaktifkan layanan berbayar, atau mendaftar ke toko aplikasi; itu langkah pemilik proyek.
- Kalau sebuah keputusan tidak tertulis di sini, pilih yang paling sederhana, tulis di `DECISIONS.md`, lalu lanjut.

### Skill wajib

Empat skill ini terpasang di `.claude/skills/` (ikut ter-commit, jadi sesi cloud dari HP juga punya) dan **selalu dipakai**:

- **ui-ux-pro-max** (`.claude/skills/ui-ux-pro-max/`, dari github.com/nextlevelbuilder/ui-ux-pro-max-skill): pakai tiap kali merancang, membangun, atau meninjau layar, komponen, warna, tipografi, atau tata letak.
- **antislop** (`.claude/skills/antislop*/`, dari github.com/miqdadbadjuber/anti-slop): pakai tiap kali membuat atau mengubah UI, teks yang dilihat pengguna (termasuk isi pelajaran), atau komentar kode. Sertakan laporan PASS/FAIL-nya.
- **ponytail** (`.claude/skills/ponytail*/`, dari github.com/DietrichGebert/ponytail): pakai tiap kali menulis, memperbaiki, merapikan, atau meninjau kode. Ambil perubahan terkecil yang menyelesaikan tugas secara penuh, tanpa fitur atau abstraksi yang tidak diminta. Tidak boleh memotong apa yang diminta di dokumen desain, validasi, keamanan, atau aksesibilitas.
- **humanizer** (`.claude/skills/humanizer/`, dari github.com/blader/humanizer): pakai tiap kali menulis atau menyunting teks yang dibaca orang (isi pelajaran, teks di layar, README, PROGRESS.md, pesan ke pemilik proyek). Skill ini ditulis untuk bahasa Inggris; untuk teks Indonesia pakai polanya (pembuka bertele-tele, daftar tiga yang dipaksakan, bahasa jualan, kalimat penutup yang mengulang), bukan contoh kata Inggrisnya. Jangan ubah blok kode, isi soal, atau jawaban.
- Subagent yang mengerjakan tugas UI atau teks wajib diberi tahu untuk memakai ui-ux-pro-max, antislop, dan humanizer. Subagent yang menulis kode wajib diberi tahu untuk memakai ponytail.
- Arah desain (warna, font, gaya) ditulis di `DESIGN.md` di root; antislop membutuhkannya.

### Alur tiap sesi

1. Baca `PROGRESS.md` dan `DECISIONS.md` dulu, supaya sesi dari HP dan dari Linux nyambung.
2. Tulis rencana singkat untuk satu milestone (atau satu bagiannya), lalu kerjakan.
3. Sebelum commit, jalankan `dart format --set-exit-if-changed .`, `flutter analyze`, dan `flutter test`. Commit hanya kalau semuanya lolos.
4. Akhiri sesi dengan memperbarui `PROGRESS.md`: apa yang selesai, apa yang belum, langkah berikutnya, dan cara mencobanya di HP.

### Git

- Kerjakan di branch per milestone (`m0-setup`, `m1-lesson-player`, dan seterusnya). Jangan push langsung ke `main`.
- Commit kecil dengan pesan jelas, satu perubahan per commit.
- Jangan `git push --force`, jangan menulis ulang riwayat, dan jangan merge ke `main` tanpa persetujuan pemilik proyek.

### Larangan

- Jangan menambah library baru tanpa alasan yang ditulis di `DECISIONS.md`. Utamakan yang sudah ada di stack.
- Jangan menghapus file, mengganti nama folder besar, atau mengubah skema data dan migrasi Supabase yang sudah jalan tanpa bertanya dulu.
- Jangan melanggar aturan main di bagian 5, walau terasa lebih cepat.
- Jangan mengerjakan apa pun dari bagian 14 sebelum diminta.
- Jangan menyalin teks, judul, soal, atau video dari kelas berbayar mana pun. Materi ditulis baru.
- Jangan mematikan tes, lint, atau pengecekan tipe supaya lolos. Perbaiki penyebabnya.
- Jangan menaruh kunci API atau kunci rahasia Supabase (`service_role`) di kode aplikasi.

### Kalau macet

- Kalau sebuah tes atau build gagal dua kali dengan cara yang sama, berhenti, jelaskan masalahnya dengan bahasa sederhana, dan tawarkan 2 pilihan jalan keluar.
- Kalau butuh sesuatu dari pemilik proyek (akun, kunci, keputusan), tulis di `PROGRESS.md` bagian "Butuh dari pemilik" dan lanjutkan bagian lain yang bisa dikerjakan.

### Gaya komunikasi

- Jelaskan ke pemilik proyek dengan bahasa Indonesia santai dan singkat. Dia masih belajar, jadi sebut istilah teknis baru sekali dengan arti singkatnya.
- Kode, nama file, dan pesan commit memakai bahasa Inggris.

