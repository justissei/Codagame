# Koleksi, keping, dan toko

Status: menunggu persetujuan pemilik, termasuk tabel barunya di Supabase.

**Kenapa:** pelajaran yang selesai sekarang cuma menambah XP. Keping memberi pengguna sesuatu yang bisa dipilih sendiri, tanpa membuat level turun waktu dibelanjakan.

**Yang sudah diputuskan pemilik (2026-12-25):**
- Tab Hadiah ganti nama jadi Koleksi, dan "Hadiah" jadi satu kategori di dalamnya.
- Mata uangnya keping. Didapat dari pelajaran, jumlahnya acak, dan tidak bisa dibeli pakai uang asli.
- Rata-rata 10 keping per pelajaran dan 30 per mini proyek. Ujian lompat kelas tidak memberi keping.
- Stiker 50 sampai 150, tema editor 150. Bingkai foto profil ikut dijual. Kelas UI/UX nanti dibeli pakai keping.
- Semuanya ikut ke akun.

**Bukan tujuan:** iklan, uang asli, isi kelas UI/UX, menjual atau memberi barang ke pengguna lain, barang yang isinya acak.

## Hitungannya

Kelas yang ada berisi 32 pelajaran dan 3 mini proyek, jadi orang yang menamatkan semuanya mendapat sekitar 410 keping. Barang di toko totalnya 1.125. Artinya orang harus memilih, dan kepingnya berhenti bertambah begitu kelasnya habis.

Karena itu ditambah satu sumber kecil: **5 keping tiap target harian tercapai,** sekali sehari. Mengulang pelajaran juga dihitung, sama seperti streak, jadi keping tetap bisa didapat setelah semua kelas tamat.

| Sumber | Keping |
|---|---|
| Pelajaran, pertama kali selesai | acak 5 sampai 15 |
| Mini proyek, pertama kali selesai | acak 20 sampai 40 |
| Target harian tercapai | 5, sekali sehari |

XP dobel tidak ikut menggandakan keping. Pelajaran yang sudah selesai sebelum fitur ini ada tetap dibayar, sekali.

## Isi toko pertama

| Barang | Harga |
|---|---|
| 4 stiker baru: Common, Uncommon, Rare, Epic | 50, 75, 100, 150 |
| 2 tema editor baru | 150 masing-masing |
| 3 bingkai foto profil | 100, 150, 200 |

- Gambarnya dibuat di kode dengan gaya ubin yang sama, seperti stiker yang ada.
- Mythic tidak dijual. Stiker dan tema dari kotak kelas, streak, dan level juga tetap cuma bisa didapat dengan belajar.
- Kelas UI/UX (usul 300) masuk toko setelah isinya jadi. Kelas yang belum ada tidak dijual.

## Tampilan

```
 Koleksi                      ◈ 85

 [  Hadiah  |  Toko  ]

 Stiker
 ┌──────────┐ ┌──────────┐
 │  gambar  │ │  gambar  │
 │ Anyaman  │ │ Mozaik   │
 │ ◈ 50     │ │ Punyamu  │
 └──────────┘ └──────────┘
 Tema editor
 ...
 Bingkai foto
 ...
```

- **Hadiah** berisi semua yang ada di tab itu sekarang: level, streak, kalender, kotak kelas. Tidak ada yang dipindah atau hilang.
- **Toko** berisi kartu dua kolom, dikelompokkan per jenis.
- Kartu diketuk membuka panel dengan contoh besar. Tema dilihat di potongan kode, bingkai dilihat di foto profil sendiri.
- Panel itu punya tombol "Beli, 50 keping" dan tulisan "Sisa kepingmu nanti 35". Setelah dibeli, tombolnya jadi "Pakai".
- Kalau kepingnya kurang, tertulis "Kurang 15 keping". Tidak ada ajakan menonton atau membeli apa pun.
- Pembelian tidak bisa dibatalkan, dan itu ditulis di panelnya.
- Layar selesai pelajaran menampilkan "+12 keping" di bawah XP.

## Belum masuk akun dan tanpa internet

- Keping butuh akun. Tamu melihat isi toko dan tombol "Masuk biar dapat keping". Pelajaran yang selesai sebagai tamu dibayar waktu dia masuk.
- Jumlah acaknya ditentukan server. Kalau HP sedang offline, layar selesai menulis "Kepingnya masuk waktu kamu online".
- Membeli butuh internet. Barang yang sudah dibeli tetap bisa dipakai saat offline.

## Pilihan cara

- **Server yang menghitung (diusulkan).** Server memberi keping saat pelajaran masuk ke akun, dan server juga yang memotongnya saat membeli. Dua HP tidak bisa membelanjakan keping yang sama. Kekurangannya, perlu internet untuk membeli.
- HP yang menghitung, lalu disinkronkan. Bisa dipakai offline, tapi saldonya gampang diubah dan bisa jadi minus kalau dua HP belanja bersamaan.

## Data

- `coin_entries`: satu buku catatan untuk semua keping, yang masuk dan yang keluar. Isinya pengguna, jenis (`lesson`, `goal`, `purchase`), untuk apa, jumlah, dan waktu. Satu hal cuma bisa dicatat sekali. Saldo adalah jumlah semua barisnya.
- `coin_lessons`: daftar pelajaran yang memberi keping, beserta batas acaknya. Pelajaran karangan tidak dibayar.
- `shop_items`: daftar barang dan harganya.
- Kolom `frame` di `profiles`: bingkai yang sedang dipakai.
- Pengguna cuma bisa membaca catatannya sendiri dan tidak bisa menulis langsung. Membeli lewat satu fungsi server, `buy_item`, yang mengunci akunnya, mengecek saldo dan harga, lalu mencatat pembelian.
- Tes memastikan daftar pelajaran dan harga di aplikasi sama dengan yang di server.

**Batas yang diketahui:** server percaya kalau HP bilang sebuah pelajaran selesai. Orang yang membongkar aplikasi bisa mengaku menamatkan semua pelajaran, atau mengaku mencapai target setiap hari. Untuk pelajaran batasnya sekitar 410 keping. Untuk target, server cuma membayar tanggal kemarin sampai besok menurut jamnya, jadi hari lama tidak bisa dikarang. Selama keping cuma untuk hiasan, itu cukup.

Akibatnya, target yang tercapai saat offline lebih dari sehari tidak mendapat 5 kepingnya. Keping pelajarannya tetap masuk.

## Tes

- Pelajaran yang sama cuma dibayar sekali, dan jumlahnya selalu di dalam batas.
- Pelajaran lama dibayar sekali saat fitur ini dipasang.
- Dua pembelian bersamaan tidak membuat saldo minus, dan barang yang sama tidak terbeli dua kali.
- Pengguna A tidak bisa membaca atau mengubah keping pengguna B, dan tidak bisa menulis kepingnya sendiri.
- Di layar: tamu, offline, keping kurang, sudah dibeli, sedang dipakai, teks besar.

## Urutan

1. Tab Koleksi dengan dua bagian. Toko belum tampil sebelum ada isinya.
2. Keping: tabel, pemberian, saldo, layar selesai pelajaran.
3. Toko: gambar stiker, tema, dan bingkai, lalu pembelian dan pemakaian.
