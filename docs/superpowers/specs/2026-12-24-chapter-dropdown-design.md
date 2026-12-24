# Bab yang bisa dibuka tutup dan ukuran yang seragam

Disetujui pemilik 2026-12-24.

## Kenapa

Pemilik mencoba tab Jalur di HP dan menemukan empat hal: tombol "Pelajari ulang" lebih besar dari judul pelajarannya, tombol itu muncul mendadak, daftar bab akan makin panjang kalau babnya bertambah, dan ukuran huruf serta kotak berbeda di tiap tab.

## Rancangan

- **Tombol "Pelajari ulang":** huruf 13, tinggi 36. Area sentuhnya tetap 48.
- **Buka tutup:** ruang untuk tombol terbuka dalam 0,2 detik, jadi pelajaran di bawahnya terdorong turun. Saat ditutup mereka naik lagi. Kalau animasi HP dimatikan, perubahannya langsung.
- **Bab jadi dropdown:** satu bab satu kotak. Judul, status, dan panah selalu terlihat; deskripsi, pelajaran, dan mini proyek ada di dalamnya. Bab yang sedang dipelajari terbuka sejak awal, lainnya tertutup. Membuka satu bab tidak menutup yang lain. Bab baru di `content/` otomatis ikut bentuk ini.
- **Kalau isinya terbuka di luar layar,** daftar bergulir sampai isinya kelihatan, tanpa mendorong judulnya keluar layar.
- **Ukuran yang sama di Beranda, Jalur, dan Pengaturan:** judul tab 24, judul kotak 18, isi dan tombol utama 16, keterangan 13. Isi pelajaran ikut naik dari 15 ke 16. Kotak: jarak dalam 16, jarak antar kotak 12, baris minimal 56.
- Lantai ubin di Beranda ikut masuk kotak, supaya semua bab tampil sama.
- "HP dan komputer lain" jadi "HP lain", karena versi web tidak dilanjutkan.

## Approaches

1. **Widget kecil sendiri, `Unfold` (dipilih).** Dipakai bab dan pelajaran, jadi gerakannya sama. Isinya sekitar 60 baris yang harus dirawat sendiri.
2. **`ExpansionTile` bawaan Flutter.** Kodenya lebih sedikit, tapi tinggi baris, garis fokus, dan bacaan pembaca layar harus diakali supaya sama dengan yang sekarang.
3. **`AnimatedSize`.** Paling pendek, tapi saat ditutup tombolnya hilang dulu baru ruangnya mengecil.

## Di luar ini

Isi pelajaran, tombol lain di bawah pelajaran, dan mini proyek (M7). Status buka tutup tidak disimpan setelah aplikasi ditutup.
