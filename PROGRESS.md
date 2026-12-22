# Progres

## M0 dan M0b (selesai, sudah di `main`)

Setup Flutter, lalu design system "Lantai tegel" (`DESIGN.md`), Beranda, dan menu bawah.

## M1: Pemutar pelajaran (branch `m1-lesson-player`)

**Sudah:**
- Model konten yang ketat (`lib/logic/content.dart`). File pelajaran yang salah format langsung bikin tes gagal, dan pesannya menyebut bagian yang salah.
- 3 pelajaran HTML dasar: Apa itu HTML, Tag dan elemen, Judul dan paragraf.
- Pemutar pelajaran untuk penjelasan dan pilihan ganda: jawaban salah boleh dicoba lagi, ada layar ringkasan dengan XP, dan tombol pelajaran berikutnya.
- Progres disimpan di HP. Beranda memakai progres asli: pelajaran berikutnya, total XP, dan satu ubin per pelajaran selesai.
- Tampilan "sedang memuat" dan pesan kalau pelajaran gagal dimuat.
- 71 tes lolos. Dicek di web: main sampai selesai, progres tetap ada setelah dimuat ulang, link langsung ke pelajaran, dan tombol tutup.

- Dicek di HP (Infinix X6853), mode gelap dan terang: main sampai selesai dengan satu jawaban salah, "Pelajaran berikutnya", tombol tutup dan tombol Back HP balik ke Beranda, progres tetap ada setelah aplikasi ditutup paksa.

**Langkah berikutnya:** M2: latihan `parsons` dan `fill_blank`, serta petunjuk bertahap (isi petunjuknya sudah ditulis di tiap soal).

## Cara coba di HP

1. Colok HP (USB debugging nyala), lalu `flutter run` di folder proyek.
2. Di Beranda, ketuk "Lanjutkan pelajaran", kerjakan sampai "Pelajaran selesai!", lalu "Balik ke beranda". Ubin pertama terpasang dan XP jadi 10.
3. Tutup aplikasinya lalu buka lagi: progresnya masih ada.

## Catatan untuk M4

- `lib/store/progress_store.dart` (tanda `// M4:`) masih menyimpan progres di HP saja. Saat login ada: gabungkan progres tamu ke tabel `lesson_progress` di Supabase, jadikan penyimpanan ini antrean offline, dan migrasikan key `completed_lessons_v1` kalau formatnya berubah.

## Butuh dari pemilik

- [ ] Setuju merge `m1-lesson-player` ke `main`?
