# Forum

Status: disetujui pemilik (2026-12-26) lewat ringkasannya. Tampilannya dibuat dulu dengan isi contoh supaya bisa dilihat pemilik. Setelah itu baru diputuskan apakah ada kategori yang dipisah, lalu tabelnya dibuat.

**Kenapa:** orang yang belajar sendirian gampang berhenti waktu macet. Forum memberi tempat bertanya, ngobrol, dan memamerkan hasil tanpa keluar dari aplikasi.

**Yang sudah diputuskan pemilik (2026-12-26):**
- Forum ada di dalam aplikasi, dengan tiga kategori: public chat, pamer project, dan pertanyaan per kelas.
- Pertanyaan juga muncul di public chat. Yang mau membalas mengetuknya dan langsung masuk ke halaman pertanyaan itu.

Bagian lain di bawah ini usul, kecuali yang disebut sebagai syarat Google Play.

**Bukan tujuan:** pesan pribadi, unggah foto, grup, pengikut, tombol suka, papan peringkat, dan keping untuk yang rajin membalas (gampang dicurangi).

## Tampilan

```
 ←  Forum
 [  Chat  |  Pertanyaan  |  Project  ]

 rani_12                        09.41
 pagi semua, baru mulai CSS nih

 ┌ Pertanyaan · CSS dasar ──────────┐
 │ Kenapa margin-ku nggak kelihatan?│
 │ budi · 3 balasan               > │
 └──────────────────────────────────┘

 [ Tulis pesan...            ] [Kirim]
```

**Chat.** Pesan terbaru di bawah. Pertanyaan baru muncul sebagai kartu di antara pesan. Kartu itu bukan salinan, jadi jumlah balasannya selalu sama dengan halaman aslinya.

**Pertanyaan.** Daftar semua pertanyaan, bisa disaring per kelas. Halamannya berisi pertanyaan, balasan, dan kotak balas. Penanya bisa menandai satu balasan sebagai "Ini membantu". Bertanya bisa dari forum dengan memilih kelas, atau dari tombol "Tanya" di pelajaran, yang otomatis mengisi kelas dan pelajarannya.

**Project.** Orang memilih mini proyek yang sudah dia selesaikan, lalu menulis keterangan singkat. Yang dikirim salinan kodenya. Orang lain bisa menjalankan hasilnya, melihat kodenya, dan berkomentar. Kode berjalan di sandbox yang sama dengan pelajaran, jadi tidak bisa membuka internet. Sebelum mengirim ada peringatan supaya nama asli dan data pribadi di halaman profil diganti dulu.

**Letaknya** (keputusan pemilik). Ikon forum ada di kanan atas Beranda, di bekas tempat foto profil. Foto profil pindah ke kanan bawah menggantikan ikon Pengaturan dan membuka halaman utama Pengaturan. Forum juga dibuka dari tombol "Tanya" di pelajaran.

## Masuk pertama kali

1. Forum cuma untuk yang sudah masuk akun, termasuk untuk membaca. Tamu melihat penjelasan singkat dan tombol masuk.
2. Orang membaca aturan forum, menyatakan umurnya minimal 13 tahun, lalu menyetujuinya. Persetujuan sebelum menulis adalah syarat Google Play. Batas umur itu usul.
3. Dia memilih nama forum yang unik, 3 sampai 20 huruf kecil, angka, atau garis bawah. Nama di Pengaturan tidak ditampilkan karena mungkin nama asli. Email tidak pernah ditampilkan.

Isi aturannya: sopan, tidak menghina atau melecehkan, tidak ada isi seksual, kekerasan, atau ilegal, tidak promosi, dan tidak membagikan nomor HP, alamat, atau sekolah.

## Menjaga forum

- Tiap pesan, balasan, dan project bisa dilaporkan. Penggunanya juga bisa dilaporkan dan diblokir. Orang yang memblokir tidak melihat tulisan dari yang diblokir.
- Tulisan yang dilaporkan tiga orang berbeda langsung disembunyikan sampai pemilik mengeceknya.
- Pemilik mengecek laporan di dashboard Supabase, sekitar sekali sehari. Dari sana dia bisa menampilkan lagi, menghapus, atau mencabut izin menulis seseorang. Caranya ditulis di README.
- Batas kirim: 5 pesan per menit, 5 pertanyaan per hari, 3 project per hari. Pesan maksimal 500 huruf dan pertanyaan 1.000.
- Link tampil sebagai teks biasa dan tidak bisa diketuk.
- Tulisan sendiri bisa dihapus, tapi tidak bisa diedit. Menghapus pertanyaan ikut menghapus balasannya, dan itu disebut sebelum dihapus.

## Supaya tidak bikin kecanduan

- Dimuat 30 tulisan sekali. Yang lebih lama baru muncul kalau tombolnya diketuk, jadi tidak ada gulir tanpa ujung.
- Tidak ada notifikasi HP. Ikon forum cuma diberi tanda kalau pertanyaan atau project milik sendiri dibalas.
- Tombol "Tanya" di pelajaran tidak muncul sendiri dan tidak memotong soal.

## Pilihan cara

- **Langsung muncul selama forum dibuka (diusulkan).** Memakai Supabase Realtime, yang sudah ada di paket kita. Server cuma mengirim tanda "ada yang baru", lalu aplikasi mengambil isinya. Dengan begitu aturan blokir dan sembunyi selalu ikut berlaku. Paket gratis menampung 200 sambungan sekaligus dan 2 juta pesan per bulan. Satu tanda ke 50 orang dihitung per penerima.
- Ambil ulang dengan ditarik. Lebih sederhana, tapi public chat terasa seperti papan pengumuman.
- Layanan chat jadi. Fiturnya lengkap, tapi menambah layanan luar dan bisa berbayar.

Kalau batas gratisnya habis, chat tetap bisa dibaca dengan memuat ulang.

## Data

- `forum_members`: nama forum, waktu menyetujui aturan, dan izin menulis.
- `forum_posts`: jenis (`chat`, `question`, `project`), penulis, kelas, pelajaran, isi, kode project, balasan yang membantu, dan tanda disembunyikan. Chat mengambil jenis `chat` dan `question` dari tabel ini.
- `forum_replies`: balasan untuk pertanyaan dan project.
- `forum_reports` dan `forum_blocks`: laporan dan blokir.

Semua batas dijaga server, bukan cuma aplikasi: persetujuan aturan, batas kirim, panjang tulisan, blokir, dan tulisan tersembunyi. Laporan tidak bisa dibaca pengguna. Stiker toko dan bingkai di foto profil cuma tampil kalau server menemukan pembeliannya. Stiker dari belajar tidak bisa dicek seketat itu karena level dihitung di HP.

## Tanpa internet

Forum butuh internet. Kalau gagal memuat, ada pesan dan tombol coba lagi. Kalau gagal mengirim, tulisannya tetap ada di kotaknya.

## Tes

- Tamu, orang yang belum setuju aturan, dan orang yang izinnya dicabut tidak bisa menulis, juga kalau memanggil server langsung.
- Pengguna tidak bisa menulis atas nama orang lain, menghapus tulisan orang lain, atau membaca laporan.
- Laporan berulang dari satu orang dihitung sekali. Laporan orang ketiga menyembunyikan tulisannya.
- Tulisan dari orang yang diblokir hilang di chat, daftar pertanyaan, dan balasan.
- Pertanyaan muncul di chat, dan mengetuknya membuka halaman yang benar.
- Kode project orang lain tidak bisa membuka internet, dan loop tanpa akhir dihentikan.
- Di layar: kosong, memuat, gagal, teks besar, mode gelap.

## Urutan

1. Aturan, nama forum, public chat, lapor, dan blokir.
2. Pertanyaan, kartunya di chat, dan tombol "Tanya" di pelajaran.
3. Pamer project.
