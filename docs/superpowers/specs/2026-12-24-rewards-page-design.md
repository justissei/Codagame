# Halaman Hadiah

Status: isi halamannya ditunjukkan ke pemilik dan tidak ada koreksi; menu bawah diputuskan pemilik (2026-12-24).

## Tujuan

Pemilik mau semua hadiah berkumpul di satu halaman, termasuk hadiah untuk streak. Sekarang kotak hadiah cuma muncul di ujung tiap bab di Jalur, dan streak belum punya hadiah.

Tidak termasuk: isi Beranda, pilihan roadmap, tema editor baru, dan pemberitahuan saat stiker streak didapat.

## Pilihan yang dipertimbangkan

- **A. Tab keempat di menu bawah.** Paling gampang ditemukan. Menu bawah jadi lebih padat. **Dipilih pemilik.**
- **B. Dibuka dari Beranda.** Menu bawah tetap tiga, tapi halamannya gampang terlewat, dan isi Beranda sendiri belum dibahas.

## Isi halaman (`/rewards`)

```
Hadiah

STREAK
5 hari berturut-turut
[ubin]  Seminggu       2 hari lagi
[ubin]  Sebulan        25 hari lagi
[ubin]  Seratus hari   95 hari lagi
Pelindung streak: 1 dari 2

KOTAK BAB
[ubin]  HTML dasar         Sudah dibuka
[ubin]  CSS dasar          Segera hadir
[ubin]  JavaScript dasar   Segera hadir
```

Angka di atas cuma contoh. CSS dan JavaScript berubah jadi "0 dari 10 selesai" begitu pelajarannya ada.

### Streak

- Tiga stiker ubin, untuk streak 7, 30, dan 100 hari.
- Stiker yang sudah didapat tetap jadi milik pengguna walau streaknya putus. Tulisannya "Sudah didapat".
- Yang belum didapat tampil sebagai ubin kosong bergaris tepi. Sisa harinya dihitung dari streak yang sedang jalan.
- Streak 0 ditulis "Belum ada streak. Penuhi target harianmu untuk memulai." Tidak ada kalimat soal streak yang hilang.

### Kotak bab

| Keadaan | Tulisan | Kalau diketuk |
|---|---|---|
| Sudah dibuka | "Sudah dibuka", dengan stikernya | Buka halaman kotaknya |
| Siap dibuka | "Siap dibuka" | Buka halaman kotaknya |
| Belum selesai | "3 dari 10 selesai" | Buka halaman kotaknya, yang menyebut isinya |
| Bab belum punya pelajaran | "Segera hadir" | Tidak bisa diketuk |

## Menu bawah (keputusan pemilik)

- Urutannya Beranda, Kelas, Jalur, Hadiah, Pengaturan. Kelas menyusul setelah desainnya disetujui, jadi sekarang ada empat tab.
- Yang tampil cuma ikon. Teksnya hanya muncul di tab yang sedang dibuka. Pembaca layar tetap menyebut nama semua tab.
- Ikon Hadiah berupa kotak kado (pilihan Claude).

## Aturan

- Hadiah selalu jelas isinya dari awal, tidak diacak, dan tidak dijual.
- Tamu juga bisa mendapat hadiah.
- Kotak hadiah di Jalur tetap ada. Tema editor tetap dipilih di Tampilan.

## Pilihan Claude

- Nama stikernya "Seminggu", "Sebulan", dan "Seratus hari". Polanya digambar dengan warna ubin yang sudah dipakai aplikasi.
- Stiker streak dihitung dari streak terpanjang di catatan belajar yang sudah ikut akun. Jadi tidak ada tabel baru di server, dan stikernya muncul lagi di HP baru.
- Yang dihitung hanya hari aktif. Hari yang ditutup pelindung menjaga streak tetap jalan, tapi tidak menambah angkanya. Ini sama dengan hitungan streak sekarang.
- Baris "Pelindung streak" juga tetap ada di Belajar, karena di sana ada penjelasan cara kerjanya.

## Tes

- Streak terpanjang: kosong, sedang jalan, sudah putus, disambung pelindung, dan tanggal yang belum datang.
- Stiker didapat tepat di hari ke-7, 30, dan 100, dan tetap ada setelah streak putus.
- Keempat keadaan kotak bab, dan ketukannya membuka halaman yang benar.
- Tab keempat bisa diketuk dan digeser, dan tab lain tetap jalan.
- Tampilan untuk tamu, mode terang, mode gelap, dan huruf 1,3 kali di lebar 360.
