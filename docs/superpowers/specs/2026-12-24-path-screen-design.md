# Tab Jalur (disetujui pemilik, 2026-12-24)

**Kenapa:** `/path` masih `PlaceholderScreen` dan tidak masuk milestone mana pun. Akibatnya pelajaran yang sudah selesai tidak bisa dibuka lagi.

**Yang dibuat:** daftar isi semua materi, di `lib/screens/path_screen.dart`.

- Tiap bab: judul, status (`chapterStatus`), deskripsi, lalu satu panel berisi baris pelajaran dan baris mini proyek.
- Baris pelajaran: ubin `TilePainter` (selesai, berikutnya, belum), judul, dan lama belajar. "Perlu masuk" menggantikan lama belajar kalau `needsLogin`.
- Ubin "berikutnya" cuma satu di seluruh materi, sama dengan pelajaran di Beranda.
- Semua pelajaran bisa diketuk, boleh loncat. Rute pelajaran yang mengurus login.
- Baris mini proyek tidak bisa diketuk dan bertulisan "Segera hadir" sampai M7.
- Pelajaran yang diulang: layar selesai tidak menulis "+10 XP", karena XP memang tidak bertambah. Tandanya `?repeat=1` di alamat `/done`, supaya tetap benar setelah web dimuat ulang.

**Pilihan lain:** jalur berkelok seperti peta game. Ditolak karena `DESIGN.md` menghindari gaya game dan judul jadi susah dibaca di HP.

**Di luar cakupan:** isi mini proyek, kotak hadiah, gulir otomatis ke bab yang sedang jalan.
