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

## M3: Kode dijalankan sungguhan (selesai, sudah di `main`)

**Sudah:**
- Kode pengguna jalan di kotak tertutup (sandbox) yang sama untuk web dan Android, tanpa akses jaringan.
- Sembilan jenis `checks`, termasuk `tagsClosed` untuk tag yang lupa ditutup.
- Loop tanpa akhir berhenti sendiri dan pesannya menjelaskan kenapa.
- Jenis soal baru `code_edit`: editor dengan nomor baris, tab Kode dan Hasil, daftar cek, konsol, dan tombol "Ulang dari awal". Di HP ada baris tombol simbol di atas keyboard.
- Soal isian di pelajaran 2 sekarang dicek dengan menjalankan kodenya. Pelajaran 3 punya soal menulis kode.
- 237 tes lolos. Tesnya menjalankan harness di Chromium sungguhan.

- Dicek di Chromium dan Firefox: jawaban benar dan salah, tanda kutip dan spasi yang berbeda, tag yang lupa ditutup, loop tanpa akhir, dan kode yang mencoba membuka internet (tidak ada yang lolos). Layar 390 dan 1280 px serta mode gelap dicek di Chromium.
- Dicek di emulator Android dengan kasus yang sama, ditambah keyboard dan baris simbol, gulir di dalam preview, link di dalam halaman, dialog "Ulang dari awal", mode gelap, dan teks besar.

Yang dibetulkan dari cek emulator dan tiga kali review:
- Di Android, tombol bisa tertahan di "Mengecek..." setelah kode yang kelamaan jalan.
- Loop di `onclick` atau `onerror` yang jalan sebelum halaman selesai dimuat dulu tidak berhenti. Ini juga yang paling mungkin membuat satu tes pernah macet.
- Mengetuk nomor baris atau pinggir editor sekarang membuka keyboard, dan kode yang digeser tidak lagi menempel ke nomor baris.
- Cek CSS sekarang membaca `transition` dengan benar.

**Belum:** cek di HP pemilik.

## M4: Akun dan sinkron progres (berhenti di tengah pengecekan, 2026-12-23)

Kodenya selesai di branch `m4-supabase`, belum di-push dan belum digabung ke `main`. 341 tes lolos.

**Sudah:**
- Masuk dengan kode lewat email, halaman Pengaturan dengan panel akun, dan progres tamu yang ikut ke akun.
- Progres yang belum terkirim menunggu di perangkat, lalu dikirim saat aplikasi dibuka lagi atau pelajaran berikutnya selesai.
- Akun A tidak bisa membaca atau mengubah data akun B. Dites di database dan lewat API publik dengan dua akun tes.
- Masuk dengan kode dicek di browser, memakai kode tes.
- Review Opus selesai. Yang dibetulkan: masuk saat internet lambat, sinkron saat jam HP terlambat, dan sinkron pertama setelah ganti akun.

**Lanjut dari sini:**
1. Di emulator: masuk dengan akun tes, selesaikan pelajaran, lalu lihat hasilnya di web. Ulangi dengan mode pesawat. Cek juga mode gelap dan teks besar.
2. Hapus dua akun tes dari Supabase. Catatan teknisnya ada di `.superpowers/sdd/2026-12-23-m4-accounts-sync/progress.md` (hanya di laptop ini).
3. Lengkapi `DECISIONS.md` dan `DESIGN.md`, build web penuh, lalu laporan akhir.
4. Bersama pemilik: coba kode dari email sungguhan di HP, lalu putuskan merge ke `main`.

**Batas yang diketahui:** kalau dua tab browser terbuka dengan akun yang sama dan satu tab keluar, tab lainnya bisa menulis balik progres lama ke komputer itu.

## Cara coba di HP

1. Colok HP (USB debugging nyala), lalu `flutter run --dart-define-from-file=.env` di folder proyek.
2. Di Beranda, ketuk "Lanjutkan pelajaran", kerjakan sampai "Pelajaran selesai!", lalu "Balik ke beranda". Ubin pertama terpasang dan XP jadi 10.
3. Tutup aplikasinya lalu buka lagi: progresnya masih ada.
4. Pelajaran 2, soal terakhir: isi kotak kosong dengan mengetuk potongan. Coba salah dulu, lalu ketuk "Minta petunjuk".
5. Pelajaran 3, soal kedua dari akhir: susun baris kodenya. Satu baris adalah pengecoh dan tidak dipakai.
6. Di soal yang sama, tahan sebuah baris sebentar sampai HP bergetar, lalu seret ke kotak jawaban. Garis berwarna menunjukkan tempat baris akan jatuh.
7. Soal berikutnya: tulis kodenya, buka tab Hasil untuk melihat halamannya, lalu ketuk "Cek jawaban". Coba hapus satu tag penutup dan lihat apa yang berubah.

## Catatan untuk M4

- `lib/store/progress_store.dart` (tanda `// M4:`) masih menyimpan progres di HP saja. Saat login ada: gabungkan progres tamu ke tabel `lesson_progress` di Supabase, jadikan penyimpanan ini antrean offline, dan migrasikan key `completed_lessons_v1` kalau formatnya berubah.

## Catatan untuk M7

Pemilik menilai materi sekarang terlalu sedikit dan kurang detail (2026-12-22). Tiga pelajaran yang ada baru contoh untuk menguji pemutar. Di M7, tulis ulang ketiganya dan pakai patokan ini untuk semua pelajaran:
- **Fundamental harus kuat** (permintaan pemilik). Dahulukan paham cara kerjanya daripada hafal banyak tag. Konsep dasar diulang lagi di pelajaran berikutnya, dan pelajaran baru tidak memakai hal yang belum diajarkan.
- Penjelasan: apa itu, dan kenapa dibutuhkan.
- Contoh kode yang bisa dilihat hasilnya, lebih dari satu kalau konsepnya butuh.
- Sebab akibat: apa yang terjadi di layar kalau kodenya diubah, salah, atau lupa ditulis.
- Tetap satu konsep dan maksimal 5 menit. Kalau tidak muat, pecah jadi dua pelajaran.

Dua hal dari review M3 yang perlu diputuskan saat menulis soal:
- Check `:not(:empty)` menganggap spasi sebagai isi. Tentukan apakah perlu check khusus "ada tulisannya".
- Sandbox selalu punya meta viewport sendiri, jadi `selectorExists` untuk tag itu selalu lolos, walau pengguna belum menulisnya.

## Catatan untuk M8

- Versi web masih mengunduh mesin gambar Flutter (CanvasKit) dan font Roboto dari server Google. Saat rilis, coba `flutter build web --no-web-resources-cdn` supaya semuanya datang dari situs sendiri.

## Butuh dari pemilik

- Pasang Java 21 sebelum membuat APK rilis: `sudo pacman -S --needed jdk21-openjdk`. Dengan Java 17, alat lint Android berhenti dengan error. `flutter run` ke HP tidak terpengaruh.
- Colok HP untuk cek M3. Terakhir kali sambungannya putus-putus dan log laptop mencatat error USB, jadi coba kabel atau port lain dulu.
- Di akhir M4: coba login di HP dengan kode dari email sungguhan.

Proyek Supabase untuk M4 sudah dibuat pemilik (`Codagame`, region Seoul). Proyek lain di akun yang sama berisi data toko online, jadi jangan disentuh.
