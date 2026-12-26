# Kunci pelajaran dan ujian lompat kelas

Status: disetujui pemilik (2026-12-25), termasuk tabel `class_skips`.

**Kenapa:** sekarang semua pelajaran bisa dibuka acak, jadi pemula gampang melompati dasar yang dia butuhkan. Orang yang sudah bisa tetap perlu jalan cepat tanpa mengulang dari awal.

**Yang sudah diputuskan pemilik (2026-12-25):** pelajaran terbuka satu per satu, yang sudah selesai tetap terbuka. Ujian khusus roadmap, 10 soal dari kelas itu, lulus kalau benar minimal 8, boleh diulang, tanpa XP dan keping.

**Bukan tujuan:** keping, toko, kelas berbayar, batas waktu ujian, nilai atau peringkat.

## Pilihan cara
Asal soal:
- **Dari soal pelajaran yang sudah ada (diusulkan).** Ada 136 soal: HTML 53, CSS 38, JavaScript 45. Semua sudah dites, dan cuma satu yang butuh penjelasan pelajarannya. Kekurangannya, sebagian soal akan ditemui lagi kalau orangnya kemudian membuka pelajarannya.
- Soal baru khusus ujian: tidak bocor, tapi perlu menulis dan mengetes sekitar 90 soal dulu.

Tempat menyimpan kelulusan:
- **Tabel baru `class_skips` di Supabase (diusulkan),** polanya sama dengan `rewards`. Kelulusan ikut ke HP lain.
- Di HP saja: tanpa tabel, tapi kelasnya terkunci lagi setelah ganti HP.

## Kunci
- Sebuah pelajaran terbuka kalau sudah selesai, atau semua pelajaran sebelum dia di kelas itu sudah selesai. Mini proyek adalah pelajaran terakhir, jadi ikut aturan ini.
- **Dari Jalur,** pelajaran pertama sebuah kelas baru terbuka setelah kelas sebelumnya selesai atau lulus ujian. Kelas "Segera hadir" tidak menghalangi.
- **Dari Kelas,** tiap kelas berdiri sendiri: pelajaran pertamanya selalu terbuka.
- Pelajaran yang sudah selesai tidak pernah terkunci lagi, termasuk yang dulu dikerjakan tidak berurutan.
- Yang terkunci tampil redup dengan ikon gembok. Diketuk, muncul pesan singkat ("Selesaikan Tag dan elemen dulu") dan tombol ke pelajaran itu.
- Kelas yang terkunci di Jalur tetap bisa dibuka halamannya. Di situ tertulis apa yang harus selesai dulu.
- Alamat langsung ke pelajaran terkunci diarahkan ke halaman kelasnya.
- Aturan masuk akun setelah kelas pertama tidak berubah.

## Ujian
- Tombol "Sudah bisa? Ambil ujian" ada di halaman kelas yang dibuka dari Jalur, di kelas yang gilirannya dan belum selesai. Jadi untuk sampai ke JavaScript, orang lulus ujian HTML dulu, lalu CSS.
- 10 soal diambil acak dari pelajaran kelas itu, tanpa mini proyek: 6 soal pilihan atau susun baris, 4 soal yang kodenya dijalankan. Soalnya dari pelajaran yang berbeda-beda sebisa mungkin.
- Satu kali jawab per soal, tanpa petunjuk. Benar atau salah baru ditunjukkan di akhir. Tanpa batas waktu.
- Kalau hasil soal gagal dicek karena sandbox tidak jalan, soalnya bisa dicek ulang dan tidak dihitung salah.
- Keluar di tengah ditanya dulu, karena jawabannya tidak disimpan.
- Tombol Lapor tetap ada di tiap soal.

## Hasil
- **Lulus (8 sampai 10):** "Kamu lulus" dengan jumlah benar, lalu tombol ke kelas berikutnya. Pelajaran di kelas yang dilompati semuanya terbuka dan boleh dikerjakan kapan saja untuk XP.
- **Belum lulus:** jumlah benar, daftar pelajaran yang soalnya salah, tombol "Mulai belajar" dan "Coba lagi". Percobaan berikutnya mengambil soal acak lagi. Tidak ada kalimat menegur.
- Kelas yang dilompati ditandai "Lulus ujian" di Jalur, dan garisnya penuh. "Lanjutkan pelajaran" di Beranda pindah ke kelas berikutnya.
- Kotak hadiah kelas itu tetap butuh semua pelajarannya selesai. Ujian juga tidak menambah streak, target harian, atau hitungan pelajaran selesai.

## Data
Tabel `class_skips (user_id, class_id, passed_at)`, kunci utama dua kolom pertama, RLS per pengguna, cuma bisa dibaca dan ditambah. Lulus sebagai tamu disimpan di HP, lalu ikut ke akun waktu masuk. Yang belum terkirim diantre seperti hadiah.

Kelulusan dihitung di HP, jadi bisa dicurangi oleh orang yang membongkar aplikasinya. Itu tidak masalah, karena tidak ada XP atau keping yang didapat.

## Tes
- Aturan kunci sebagai fungsi murni: urutan, pelajaran selesai yang tidak berurutan, Jalur dan Kelas, kelas "Segera hadir", kelas yang dilompati.
- Pengambilan soal: selalu 10, tidak ada yang kembar, susunannya 6 dan 4, untuk ketiga kelas.
- 7 benar belum lulus, 8 lulus.
- Pengguna A tidak bisa membaca kelulusan pengguna B.

## Urutan
1. Kunci di Jalur dan Kelas.
2. Ujian dan hasilnya, disimpan di HP.
3. Tabel Supabase dan sinkron.
