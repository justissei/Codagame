# Kelas dan roadmap

Disetujui pemilik proyek 2026-12-24, langsung dibangun.

## Tujuan

Orang bisa mencari satu topik lalu belajar dari situ, atau mengikuti urutan yang sudah disusun. Materi cukup ditulis sekali dan bisa dipakai di beberapa roadmap.

## Istilah

- **Kelas:** satu topik utuh berisi pelajaran, mini proyek, dan kotak hadiah. Tiga bab yang ada sekarang jadi kelas pertama. Di layar, kata "bab" diganti "kelas". Di kode namanya tetap `Chapter`, dan id serta folder tidak berubah supaya progres lama aman.
- **Roadmap:** daftar kelas berurutan. Progres dicatat per pelajaran, jadi kelas yang dipakai di dua roadmap cukup diselesaikan sekali.

## Layar

- **Menu bawah:** Beranda, Kelas, Jalur, Hadiah, Pengaturan.
- **Kelas (`/classes`):** kolom "Cari kelas", lalu daftar kelas. Pencarian melihat judul, deskripsi, dan judul pelajaran. Kalau tidak ada yang memuat semua ketikan, kelas dengan kata cocok terbanyak yang muncul, jadi "belajar html" tetap ketemu. Ketuk kelas untuk melihat pelajarannya di tempat, memakai kotak yang sama dengan Jalur. Kalau tidak ada yang cocok, layar bilang begitu dan memberi tombol untuk menampilkan semua kelas.
- **Jalur:** kotak "Roadmap: Fullstack" di atas. Kalau diketuk, daftar roadmap terbuka. Fullstack aktif, yang lain bertanda "Segera hadir" dan tidak bisa dipilih.

## Data

`content/path.json` tetap memuat daftar kelas di `chapters`, ditambah:

- `roadmaps`: `title`, `description`, `chapters` (id kelas berurutan; kosong berarti segera hadir). Roadmap pertama wajib punya kelas. Id yang tidak dikenal atau dobel ditolak.
- `soon`: kelas yang belum ada isinya sama sekali, cukup `title` dan `description`. Sekarang baru React.

## Pilihan yang dipertimbangkan

1. **Kelas = topik utuh, roadmap = daftar kelas (dipilih).** Data lama tidak berubah.
2. Kelas = satu pelajaran. Hasil pencarian jadi terlalu banyak dan pecah.
3. Materi ditulis ulang per roadmap. Progres dan perbaikan isi jadi dobel.

## Belum dikerjakan

- Menyimpan roadmap pilihan. Baru perlu saat ada dua roadmap yang bisa dibuka.
- Label gratis dan berbayar. MVP tidak punya pembayaran, dan HTML, CSS, serta JavaScript dasar tetap gratis.
- Beranda tetap seperti sekarang sampai dibahas sebagai dashboard.
- Tamu tetap hanya bisa membuka kelas pertama tanpa masuk.
