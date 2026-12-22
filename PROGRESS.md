# Progres

## M0 dan M0b (selesai, sudah di `main`)

Setup Flutter, lalu design system "Lantai tegel" (`DESIGN.md`), Beranda, dan menu bawah.

## M1: Pemutar pelajaran (selesai, sudah di `main`)

**Sudah:**
- Model konten yang ketat (`lib/logic/content.dart`). File pelajaran yang salah format langsung bikin tes gagal, dan pesannya menyebut bagian yang salah.
- 3 pelajaran HTML dasar: Apa itu HTML, Tag dan elemen, Judul dan paragraf.
- Pemutar pelajaran untuk penjelasan dan pilihan ganda: jawaban salah boleh dicoba lagi, ada layar ringkasan dengan XP, dan tombol pelajaran berikutnya.
- Progres disimpan di HP. Beranda memakai progres asli: pelajaran berikutnya, total XP, dan satu ubin per pelajaran selesai.
- Tampilan "sedang memuat" dan pesan kalau pelajaran gagal dimuat.
- 71 tes lolos. Dicek di web: main sampai selesai, progres tetap ada setelah dimuat ulang, link langsung ke pelajaran, dan tombol tutup.

- Dicek di HP (Infinix X6853), mode gelap dan terang: main sampai selesai dengan satu jawaban salah, "Pelajaran berikutnya", tombol tutup dan tombol Back HP balik ke Beranda, progres tetap ada setelah aplikasi ditutup paksa.

## M2: Susun baris, isian, petunjuk (selesai, sudah di `main`)

**Sudah:**
- Latihan susun baris (`parsons`): ketuk baris untuk menyusun, ketuk lagi untuk mengembalikan. Semua urutan benar yang ditulis diterima, baris pengecoh ikut diacak.
- Latihan isian (`fill_blank`): ketuk potongan untuk mengisi kotak kosong, ketuk kotak untuk mengosongkan.
- Petunjuk bertahap di semua jenis soal, ditawarkan setelah salah sekali.
- Soal isian di pelajaran 2, soal susun baris di pelajaran 3.
- 109 tes lolos.

Dicek di web (lebar 390 dan 1280) dan di HP (mode gelap dan terang), dari jawaban salah sampai layar ringkasan. Petunjuk muncul setelah salah, urutan baris alternatif diterima, baris pengecoh boleh ditinggal, dan kotak isian bisa dikosongkan lagi.

Empat hal dibetulkan saat cek:
- Pindah pelajaran lewat link tidak lagi membawa jawaban dari pelajaran sebelumnya.
- Link langsung ke pelajaran tidak lagi lari ke Beranda.
- Nomor baris di soal susun tetap rapi saat kodenya turun ke baris kedua.
- Kode di soal isian turun ke baris baru, jadi kotak kedua tidak terpotong di HP.

## M2 rapikan (sudah di `main`)

Permintaan pemilik setelah mencoba M2 di HP:
- Petunjuk ditulis ulang supaya bisa dipahami tanpa harus ingat penjelasan sebelumnya. Dua soal "dari contoh tadi" sekarang menampilkan kodenya sendiri.
- Kotak kode yang bisa digeser punya garis geser dan ujung kanan yang memudar.
- Baris soal susun bisa ditahan lalu diseret: masuk ke kotak jawaban, pindah urutan, atau kembali ke bawah. Ketuk tetap jalan.
- Efek pantul saat baris masuk (disetujui pemilik).
- Dari review M2: soal susun tidak pernah dibuka dalam urutan yang sudah benar, layar menggulir ke pesan setelah Cek, dan petunjuk soal isian tidak lagi membocorkan jawaban.
- Dari review akhir: baris yang dilepas di celah jatuh di celah itu, salinan baris tetap di bawah jari, garis geser terbaca di mode terang, dan enam petunjuk ditulis ulang.
- 137 tes lolos. Sudah dicek di HP, mode gelap dan terang.

**Langkah berikutnya:** M3: sandbox web dan native, `code_edit`, panel konsol, semua jenis `checks`.

## Cara coba di HP

1. Colok HP (USB debugging nyala), lalu `flutter run` di folder proyek.
2. Di Beranda, ketuk "Lanjutkan pelajaran", kerjakan sampai "Pelajaran selesai!", lalu "Balik ke beranda". Ubin pertama terpasang dan XP jadi 10.
3. Tutup aplikasinya lalu buka lagi: progresnya masih ada.
4. Pelajaran 2, soal terakhir: isi kotak kosong dengan mengetuk potongan. Coba salah dulu, lalu ketuk "Minta petunjuk".
5. Pelajaran 3, soal terakhir: susun baris kodenya. Satu baris adalah pengecoh dan tidak dipakai.
6. Di soal yang sama, tahan sebuah baris sebentar sampai HP bergetar, lalu seret ke kotak jawaban. Garis berwarna menunjukkan tempat baris akan jatuh.

## Catatan untuk M3

- Soal isian yang berupa kode masih dicocokkan dengan `accepted`. Setelah sandbox ada, pindahkan ke `checks` yang menjalankan kodenya.

## Catatan untuk M4

- `lib/store/progress_store.dart` (tanda `// M4:`) masih menyimpan progres di HP saja. Saat login ada: gabungkan progres tamu ke tabel `lesson_progress` di Supabase, jadikan penyimpanan ini antrean offline, dan migrasikan key `completed_lessons_v1` kalau formatnya berubah.

## Catatan untuk M7

Pemilik menilai materi sekarang terlalu sedikit dan kurang detail (2026-12-22). Tiga pelajaran yang ada baru contoh untuk menguji pemutar. Di M7, tulis ulang ketiganya dan pakai patokan ini untuk semua pelajaran:
- **Fundamental harus kuat** (permintaan pemilik). Dahulukan paham cara kerjanya daripada hafal banyak tag. Konsep dasar diulang lagi di pelajaran berikutnya, dan pelajaran baru tidak memakai hal yang belum diajarkan.
- Penjelasan: apa itu, dan kenapa dibutuhkan.
- Contoh kode yang bisa dilihat hasilnya, lebih dari satu kalau konsepnya butuh.
- Sebab akibat: apa yang terjadi di layar kalau kodenya diubah, salah, atau lupa ditulis.
- Tetap satu konsep dan maksimal 5 menit. Kalau tidak muat, pecah jadi dua pelajaran.

## Butuh dari pemilik

Tidak ada untuk saat ini.
