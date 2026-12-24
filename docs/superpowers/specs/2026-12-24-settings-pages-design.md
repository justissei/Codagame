# Pengaturan per kategori, dan tema aplikasi

Status: menunggu persetujuan pemilik (2026-12-24).

## Tujuan

Pengaturan sekarang berupa lima kotak panjang yang harus digulir. Pemilik mau orang cepat menemukan yang dicari, dengan sedikit penjelasan, dan bisa memilih tema aplikasi sendiri.

Tidak termasuk: halaman Hadiah, isi Beranda, dan pilihan roadmap. Ketiganya dibahas terpisah.

## Pilihan yang dipertimbangkan

- **A. Daftar baris dalam satu halaman,** pilihannya muncul dari bawah layar. Semua nilai langsung kelihatan, tapi baris dan panel bawah bercampur di satu tempat.
- **B. Tiga kotak dengan tombol langsung.** Paling sedikit ketukan, tapi tetap panjang.
- **C. Halaman terpisah per kategori.** Halaman depan paling bersih, dengan satu ketukan tambahan. **Dipilih pemilik,** dengan semua pengaturan dipertahankan.

## Halaman depan (`/settings`)

Tiga baris. Tiap baris berisi ikon, nama kategori, ringkasan nilainya, dan panah kecil di kanan.

| Baris | Ringkasan |
|---|---|
| Akun | Email. Tamu: "Belum masuk". Kalau perlu perhatian: "Sesimu habis", "2 pelajaran belum terkirim", atau "Belum tersambung" |
| Belajar | "Target 1 pelajaran, pengingat mati" atau "..., pengingat 19.00" |
| Tampilan | "Ikut HP, editor Kebun malam" |

## Isi tiap kategori

Di dalam kategori, pengaturannya langsung bisa diubah, jadi tidak ada lapisan ketiga.

- **Akun** (`/settings/account`): email dan status sinkron, nama, lalu "Keluar" paling bawah. Tamu melihat tombol "Masuk" dengan satu kalimat alasannya. Nama tetap bisa diisi tamu.
- **Belajar** (`/settings/learning`): target harian 1 sampai 5, pelindung streak, sakelar dan jam pengingat.
- **Tampilan** (`/settings/display`): tema aplikasi dan tema editor.

Penjelasan paling panjang satu kalimat per pengaturan. Pesan yang dibutuhkan orang untuk bertindak (notifikasi diblokir, sesi habis, progres belum terkirim) tetap lengkap.

## Tema aplikasi

- Pilihan: "Ikut HP", "Terang", "Gelap". Bawaannya "Ikut HP". Berubah seketika saat diketuk.
- Disimpan di HP saja, dan tetap berlaku setelah keluar akun (pilihan Claude: ini selera untuk HP itu).
- Dibaca sebelum layar pertama tampil, supaya tidak berkedip dari terang ke gelap.
- Tidak mengubah tema editor, yang punya warna sendiri di kedua mode.

## Perilaku (pilihan Claude)

- Halaman kategori dibuka di atas tab, dengan tombol kembali di kiri atas. Tombol kembali HP juga balik ke Pengaturan.
- Di baris Tampilan tanpa hadiah yang sudah dibuka, tema editor tetap terlihat dengan satu kalimat cara mendapatkannya.
- `/settings` tetap alamat yang sama, jadi tautan yang sudah ada tidak berubah.

## Tes

- Ringkasan tiap baris untuk tamu, sudah masuk, sesi habis, belum terkirim, dan pengingat mati atau nyala.
- Tiap baris membuka halamannya, dan tombol kembali balik ke Pengaturan.
- Semua tes pengaturan yang ada tetap lolos di halaman barunya.
- Tema tersimpan setelah aplikasi dibuka ulang dan setelah keluar akun. Data yang rusak kembali ke "Ikut HP".
- Tampilan di mode terang, mode gelap, dan huruf 1,3 kali.
