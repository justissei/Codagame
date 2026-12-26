# Profil, Beranda, stiker kelas, dan tambahan forum

Status: disetujui pemilik (2026-12-26), dengan satu tambahan: email tidak ditampilkan di Profil dan di daftar Pengaturan.

**Kenapa:** hasil tes mandiri pemilik (2026-12-26). Profil jadi tempat menunjukkan diri dan hasil belajar, Beranda jadi tempat memutuskan langkah berikutnya, dan pertanyaan di forum punya konteks.

Permintaan pemilik ditulis apa adanya di tiap bagian. Yang bertanda **(usul)** belum dia minta.

## 1. Profil

Tab kanan bawah bernama "Profil". Ikon gerigi di kanan atas membuka halaman Pengaturan yang isinya sama seperti sekarang.

```
                         [gerigi]
          ( foto besar )
              Rani
        Calon front end
   Lagi belajar HTML sambil kerja.
        [s] [s] [s] [s]
          Ubah profil

 ┌ Streak terpanjang      12 hari ┐
 │ Rank                   Perakit │
 └ XP                         230 ┘
 Roadmap: Fullstack     ▓▓░░  8/35
 [ HTML dasar 8/13 ] [ CSS dasar 0/10 ]
 [ kalender belajar ]
```

- Urutannya: foto besar di tengah, nama, role, deskripsi kalau ada, stiker pilihan, kartu pencapaian tiga baris, kemajuan roadmap, kartu kelas, lalu kalender dari Koleksi.
- "Ubah profil" membuka satu halaman untuk foto, nama, role, deskripsi, dan stiker. **(usul)** Deskripsi maksimal 150 huruf dan stiker maksimal 4 dari yang sudah terbuka.
- **(usul)** Role adalah arah belajar: Calon front end, Calon back end, Calon full stack, Calon desainer UI/UX, Masih cari arah. Tidak menanyakan sekolah atau pekerjaan, karena profil bisa dilihat orang lain.
- **(usul)** Rank memakai tingkatan yang sudah ada (Pemula sampai Arsitek). Peringkat antar pengguna tetap ditunda.
- Role, deskripsi, dan stiker ikut ke akun lewat kolom baru di `profiles`. Tamu menyimpannya di HP dulu.

## 2. Stiker kelas

- Tiap kelas yang tamat memberi satu stiker bergambar materinya: HTML, CSS, dan JavaScript.
- **(usul)** Tiap mini proyek juga memberi satu stiker: Halaman profil, Landing page, To-do list. Jadi ada enam stiker baru yang bisa didapat sekarang.
- **(usul)** Kelas lain mendapat stikernya waktu kelasnya dibuka. Stiker yang belum mungkin didapat tidak ditampilkan.
- Kelas dihitung tamat kalau semua pelajarannya selesai. Lulus ujian lompat kelas tidak dihitung.
- Gambarnya dibuat sendiri dengan warna ubin Kodelima, bukan menyalin logo resmi.
- Stiker dari kotak kelas tetap ada. Yang sudah menamatkan kelas langsung mendapat stiker barunya.

## 3. Beranda

Yang penting terlihat tanpa menggulir di HP ukuran biasa. Teks besar atau layar pendek tetap bisa digulir.

```
 Halo, Rani                  [forum]
 ┌ HTML dasar            4 dari 13 ┐
 │ ▓▓▓░░░░░░                       │
 │ Tingkatan judul · 4 menit       │
 └ [ Lanjutkan pelajaran ]         ┘
 ┌ Target    ┐ ┌ Streak         ┐
 │ 0 dari 1  │ │ 1 hari         │
 └ jam 19.00 ┘ └ dijaga         ┘
 ┌ Minggu ini  [] [] [] [] [] [] []┐
 └ 3 pelajaran · 30 XP             ┘
 Terbaru: Kelas CSS dasar sudah dibuka >
 [ Tanya ] [ Ulangi ] [ Toko ] [ Jalur ]
```

- Isinya sesuai permintaan: kemajuan, lanjutan materi terakhir, target dan jadwal, hasil belajar, info terbaru, dan jalan cepat.
- Kotak yang punya rincian bisa diketuk: target ke pengaturan Belajar, streak dan minggu ini ke kalender di Profil.
- "Terbaru" cuma satu baris: balasan forum, kotak yang siap dibuka, atau kelas baru. Tidak ada daftar tanpa ujung.
- "Ulangi" membuka pelajaran yang paling lama tidak disentuh. **(usul)**
- Hasil belajar memakai jumlah pelajaran dan XP minggu ini. Persentase jawaban benar belum bisa ditampilkan karena belum pernah dicatat.
- "Terakhir dipelajari" dan "Kelas baru" tidak lagi jadi deretan kartu di Beranda. Kartu kelas ada di Profil dan tab Kelas.

## 4. Tambahan forum

- Tiga kategori tetap di satu halaman.
- Foto atau nama orang di chat, pertanyaan, dan project membuka profilnya. **(usul)** Yang terlihat: foto, nama forum, role, deskripsi, stiker, pencapaian, dan kelas. Nama di Pengaturan, email, dan kalender tidak ikut. Dari situ dia bisa dilaporkan atau diblokir.
- "Tanya" di pelajaran melampirkan pelajaran dan langkah yang sedang dibuka. Di halaman pertanyaan, lampiran itu tampil sebagai kartu yang membuka pelajarannya. **(usul)** Di soal kode, kode yang sedang ditulis ikut dilampirkan dan bisa dilepas sebelum dikirim.
- Satu foto per pertanyaan. **(usul)** Foto dikecilkan dan data lokasinya dihapus di HP sebelum dikirim, dan orang diingatkan supaya tidak mengirim wajah atau data pribadi.
- Foto butuh paket `image_picker` dari tim Flutter dan Supabase Storage. Paket gratis menampung 1 GB. Dengan foto sekitar 200 KB, itu cukup untuk sekitar 5.000 foto.
- Pertanyaan yang dihapus ikut menghapus fotonya. Laporan tiga orang juga menyembunyikan fotonya.

## 5. Ukuran elemen

Aturan yang dipakai di semua layar, lalu dicek satu per satu:

| Fungsi | Ukuran |
|---|---|
| Tindakan utama di layar | satu, selebar layar, tinggi 48 |
| Tindakan kedua | tombol kecil atau teks, tinggi terlihat 36, area ketuk 48 |
| Angka yang dicari orang | 24 |
| Judul kotak | 16 sampai 18 |
| Keterangan | 13 |
| Ikon di baris, di menu, di jalan cepat | 24 |
| Foto profil | 28 di menu, 40 di daftar, 112 di Profil |

Yang sudah pas dibiarkan. Tiap layar difoto sebelum dan sesudahnya, di mode terang dan gelap.

## Pilihan cara

- **Satu halaman Profil untuk diri sendiri dan orang lain (diusulkan).** Tampilannya sama, bagian pribadi disembunyikan. Lebih sedikit kode dan selalu konsisten.
- Dua halaman terpisah. Lebih bebas diatur, tapi tiap perubahan dikerjakan dua kali.

## Tes

- Profil: kosong, terisi penuh, teks besar, tamu, dan sinkron antar HP. Role dan stiker karangan ditolak server.
- Orang lain tidak bisa membaca email, nama di Pengaturan, atau kalender, juga kalau memanggil server langsung.
- Stiker kelas terbuka setelah tamat, tidak terbuka lewat ujian, dan muncul untuk yang sudah tamat sebelumnya.
- Beranda muat tanpa menggulir di layar 360 x 800 dengan teks biasa, termasuk waktu semua kelas tamat.
- Foto yang dikirim tidak punya data lokasi, dan foto di atas batas ukuran ditolak server.

## Urutan

1. Profil dan pindahan Pengaturan.
2. Stiker kelas.
3. Beranda.
4. Forum: tabel, aturan, lapor dan blokir, lalu profil orang lain, lampiran, dan foto.
5. Pengecekan ukuran di semua layar.
