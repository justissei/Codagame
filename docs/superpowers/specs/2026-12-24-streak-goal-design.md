# M5 bagian 1: streak, target harian, "cukup untuk hari ini"

Disetujui pemilik 2026-12-24 (opsi A). Bagian 2 (kotak hadiah) dan bagian 3 (pengingat, nama) punya rancangan sendiri.

## Kenapa

Pengguna butuh alasan kecil untuk kembali besok dan titik selesai yang jelas hari ini. Ini kebiasaan sehat, bukan candu (aturan main 8).

## Pilihan penyimpanan

- **A, dipilih:** simpan catatan "pelajaran X dikerjakan tanggal Y". Streak dan freeze dihitung dari catatan itu. Catatan dari dua HP yang sama-sama offline tinggal digabung.
- **B, tabel `activity_days` dan `streak_freezes` di brief:** lebih ringkas, tapi angka dari dua HP bisa saling menimpa.

## Aturan

- Pelajaran yang diulang ikut dihitung untuk target dan streak. XP tidak bertambah. Pelajaran yang sama di hari yang sama dihitung sekali.
- Target harian 1 sampai 5 pelajaran, awalnya 1. Tiap catatan menyimpan target saat itu, jadi mengganti target tidak mengubah hari yang lewat. Kalau catatan satu hari punya target berbeda, yang terkecil yang berlaku.
- Menurunkan target juga berlaku untuk catatan hari ini. Menaikkan target tidak membatalkan hari yang sudah tercapai.
- Hari aktif: jumlah pelajaran pada tanggal itu mencapai target. Hari ini yang belum tercapai tidak memutus streak.
- Dapat 1 freeze tiap 7 hari aktif (tidak harus berurutan), maksimal menyimpan 2. Tiap hari bolong memakai satu freeze. Hari yang ditutup freeze tidak menambah angka streak. Freeze tidak terpakai saat streak 0.
- Tanggal diambil dari jam HP saat pelajaran selesai, lalu tidak berubah. Tanggal setelah hari ini diabaikan sampai harinya tiba.
- Progres sebelum M5 diisi dari waktu selesai yang sudah tercatat, dengan target 1.

## Data

Tabel baru `lesson_activity (user_id, day, lesson_id, goal)`, kunci utama tiga kolom pertama, RLS per pengguna, tidak bisa dihapus lewat aplikasi. Target memakai kolom yang sudah ada, `profiles.daily_goal_lessons`. Target yang diganti di HP ini menang atas target di akun; kalau tidak pernah diganti, target akun yang dipakai.

## Layar

- **Beranda:** kanan atas "5 hari · 30 XP"; streak 0 tidak ditampilkan. Kotak pertama punya baris "Target hari ini: 0 dari 1 pelajaran", lalu "Target hari ini tercapai".
- **Selesai pelajaran, target tercapai:** judul "Cukup untuk hari ini!", XP, streak. Tombol utama "Balik ke beranda", tombol kedua "Satu lagi".
- **Selesai pelajaran, target belum:** seperti sekarang, ditambah baris target hari ini.
- **Pengaturan:** kotak "Target harian" dengan pilihan 1 sampai 5 dan jumlah freeze yang tersimpan.
- Streak yang putus tidak diberi pesan apa pun.

## Cek selesai

Tes `streak.dart` lolos untuk pergantian bulan, tahun, dan zona waktu; pengguna A tidak bisa membaca atau mengubah catatan B; dua HP digabung dengan benar; dicek di HP.
