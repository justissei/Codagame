# Tiga saran pemilik (disetujui 2026-12-24)

1. **Baris susun mengecil saat ditahan.** Salinan yang terangkat mengecil ke 0.94 dalam 120 ms, berpusat di jari. Tujuannya supaya jelas baris mana yang sedang dipegang. Efek pantul saat mendarat tetap.
2. **Jalur: label dan tombol.** Catatan baris pindah ke bawah judul ("Selesai · 4 menit"). Mengetuk pelajaran yang sudah selesai membuka tombol "Pelajari ulang" di bawahnya, satu baris pada satu waktu. Pelajaran yang belum selesai langsung terbuka. Tempat tombol ini disiapkan untuk aksi lain nanti (misalnya sertifikat), yang belum dibuat sekarang.
3. **Geser antar tab, hanya di aplikasi HP.** Layar mengikuti jari dan menu bawah ikut pindah. Mengetuk menu memakai geser yang sama. Web tidak berubah, termasuk di browser HP, karena tampilannya mau diubah nanti.

Kalau animasi dimatikan di HP: baris langsung kecil, dan ketukan menu langsung pindah. Geser dengan jari tetap jalan.

**Cara geser:** `StatefulShellRoute` dari go_router dengan `PageView`. Web tetap memakai `ShellRoute` lama. Pilihan lain, `PageView` buatan sendiri di luar router, ditolak karena alamat halaman dan tombol Back harus disamakan manual.
