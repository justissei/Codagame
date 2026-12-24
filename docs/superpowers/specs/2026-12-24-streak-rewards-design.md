# Hadiah tambahan: pelindung streak dan XP dobel

Disetujui pemilik 2026-12-24: pelindung streak dari kotak bab, dan XP dobel dari stiker streak dengan batas waktu 30 menit, 1 jam, atau 2 jam dan masa berlaku 1, 3, atau 7 hari. Rincian lain di bawah adalah usulan Claude.

## Kenapa

Menyelesaikan bab dan menjaga streak dapat hadiah yang berguna, selain stiker dan tema. Keduanya didapat dari belajar, isinya tetap, dan tidak bisa dibeli.

## Pelindung streak dari kotak bab

- Tiap kotak bab yang dibuka memberi 1 pelindung, di luar 1 pelindung tiap 7 hari aktif.
- Simpanan maksimal tetap 2. Kalau penuh, pelindung dari kotak menunggu dan masuk sendiri begitu ada tempat.
- Pelindung berlaku mulai hari kotaknya dibuka. Hari bolong sebelum itu tidak ikut ditutup.

## XP dobel dari stiker streak

| Stiker | XP dobel | Berlaku sampai |
|---|---|---|
| Seminggu (7 hari) | 30 menit | 1 hari setelah stiker didapat |
| Sebulan (30 hari) | 1 jam | 3 hari setelahnya |
| Seratus hari | 2 jam | 7 hari setelahnya |

- Pengguna menyalakannya sendiri di tab Hadiah. Ada konfirmasi dulu, karena waktunya langsung jalan dan tidak bisa dijeda.
- Masa berlaku habis pada akhir hari itu. Stiker yang didapat Senin dengan masa berlaku 1 hari bisa dipakai sampai Selasa tengah malam.
- Pelajaran baru yang selesai sebelum waktunya habis dapat XP dua kali lipat. Mengulang pelajaran tetap tidak menambah XP.
- Tiap stiker memberi XP dobel satu kali. Hanya satu yang bisa jalan, jadi tidak pernah jadi empat kali lipat.

## Yang terlihat

- **Hadiah, baris stiker:** yang belum didapat menampilkan isinya ("7 hari lagi, isinya XP dobel 30 menit"). Yang siap dipakai punya tombol "Mulai XP dobel" dan batas berlakunya. Yang sedang jalan menampilkan jam selesainya. Setelah dipakai atau lewat, barisnya kembali ke "Sudah didapat", tanpa pesan hangus.
- **Ringkasan pelajaran:** "+20 XP, dobel" kalau sedang jalan. Saat stiker baru didapat, satu baris memberi tahu stikernya dan XP dobel yang menunggu di Hadiah. Tanpa baris ini orang bisa melewatkan masa berlaku sehari.
- **Kotak bab:** isinya bertambah "1 pelindung streak".

Tidak ada notifikasi soal XP dobel, dan layar "Cukup untuk hari ini" tidak berubah. Aturan main 8 melarang pengingat yang bikin merasa bersalah.

## Pilihan cara menyimpan

- **Dipilih:** memakai tabel `rewards` yang sudah ada. Waktu kotak dibuka dan waktu XP dobel dinyalakan masuk ke `earned_at`. Pelindung dan total XP dihitung dari catatan itu, jadi sama di semua HP dan tidak perlu migrasi.
- **Kolom atau tabel baru:** datanya lebih eksplisit, tapi butuh migrasi dan angkanya bisa berbeda dengan catatan belajarnya.
- **Simpan di HP saja:** paling sedikit kodenya, tapi hilang saat ganti HP.

Kotak yang sudah dibuka sebelum fitur ini ada juga dapat pelindung. Tanggalnya diambil dari akun, atau dari pelajaran terakhir yang selesai di bab itu kalau belum pernah terkirim.

## Batas yang diketahui

- Waktu memakai jam HP, jadi bisa diakali dengan mengubah jam. XP tidak dipakai untuk peringkat, jadi dibiarkan.
- Baru ada 3 pelajaran sampai M7, jadi XP dobel belum banyak terpakai.

## Cek selesai

Tes untuk pelindung yang menunggu saat penuh, hari bolong sebelum kotak dibuka, batas masa berlaku di pergantian hari dan bulan, pelajaran yang selesai tepat sebelum dan sesudah waktunya habis, pelajaran ulangan, dan hasil yang sama di dua HP. Lalu dilihat di HP dengan tema terang dan gelap.
