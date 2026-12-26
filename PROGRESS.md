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

## M4: Akun dan sinkron progres (selesai, sudah di `main`)

368 tes lolos.

**Akun dan sinkron:**
- Masuk dengan kode lewat email, halaman Pengaturan dengan panel akun, dan progres tamu yang ikut ke akun.
- Progres yang belum terkirim menunggu di perangkat, lalu dikirim saat aplikasi dibuka lagi atau pelajaran berikutnya selesai.
- Akun A tidak bisa membaca atau mengubah data akun B. Dites di database dan lewat API publik dengan dua akun tes, yang sekarang sudah dihapus.
- Dicoba pemilik di HP: masuk dengan kode dari email sungguhan, dan progres pindah antar perangkat.

**Permintaan pemilik di jalan:**
- Nama aplikasi ganti dari Codagame ke Kodelima.
- Editor kode memakai keyboard biasa, bukan "safe keyboard" bawaan Infinix.
- Tab Jalur berisi semua bab dan pelajaran. Tiap bab bisa dibuka tutup, dan pelajaran yang selesai punya tombol "Pelajari ulang".
- Geser kiri kanan untuk pindah tab, dan baris kode yang mengecil saat ditahan.
- Ukuran huruf dan kotak sama di Beranda, Jalur, dan Pengaturan.
- Fokus ke aplikasi Android; web cuma landing page.

Bab yang dibuka tutup dan ukuran baru sudah dicek di HP: mode gelap, mode terang, dan huruf 1,3 kali lebih besar.

## M5: Streak, target harian, hadiah, pengingat (berjalan, branch `m5-streak`)

**Bagian 1, sudah:**
- Streak harian di kanan atas Beranda, dan target harian 1 sampai 5 pelajaran di Pengaturan.
- Begitu target tercapai, ringkasan pelajaran berubah jadi "Cukup untuk hari ini!". Tombol utamanya "Balik ke beranda"; yang masih mau lanjut bisa pilih "Satu lagi".
- Pelindung streak: dapat satu tiap 7 hari aktif, paling banyak menyimpan 2, terpakai sendiri kalau bolong.
- Mengulang pelajaran ikut dihitung untuk streak dan target.
- Streak dan target ikut ke akun. Progres lama diisi dari tanggal selesainya.
- Tulisan "Selesai" di Jalur sekarang hijau.

**Bagian 2, sudah:**
- Tiap bab punya kotak hadiah, terbuka setelah semua pelajarannya selesai. Isinya satu tema editor dan satu stiker ubin.
- Kotaknya bisa dibuka dari ringkasan pelajaran atau dari Jalur. Stikernya terpasang di judul bab.
- Tema editor dipilih di Pengaturan. Yang berubah cuma warna editor kode, bukan seluruh aplikasi.
- Hadiah ikut ke akun. Tabel `rewards` sudah dipasang di Supabase dan aturan aksesnya sudah dites di sana.

**Selesai (bagian 3, pengingat dan nama):**
- Pengingat harian di Pengaturan, mati secara bawaan. Izin notifikasi baru diminta saat sakelarnya dinyalakan. Hari yang targetnya sudah tercapai dilewati.
- Nama panggilan, boleh kosong. Kalau diisi, Beranda menyapa "Halo, Rani". Nama ikut ke akun, jam pengingat tidak.

**Belum:**
- **Pengingat di HP Infinix.** Sistem HP-nya menahan alarm selama aplikasi tidak dibuka, jadi pengingatnya tidak datang. Penyebab dan hasil tes ada di `DECISIONS.md`. Pengecualian baterai Android sudah dites dan tidak menolong. Ditunda atas permintaan pemilik (2026-12-24): dibereskan di akhir, sebelum rilis (M8), mulai dari pengaturan "autostart" milik Infinix.
- Sudah dicek di HP (mode gelap): Beranda, Jalur, Pengaturan, target harian, nama, izin notifikasi, dan jadwal pengingat. Belum dicek di HP: buka kotak hadiah, keluar akun, pesan saat notifikasi diblokir, mode terang, dan huruf besar.
- Minta izin pemilik untuk merge ke `main`. Review seluruh branch sudah selesai dan temuannya sudah dibetulkan.

**Cara coba bagian 1:** ulang satu pelajaran dari Jalur sampai selesai. Muncul "Cukup untuk hari ini!", lalu Beranda menampilkan streak. Ganti target ke 2 di Pengaturan; Beranda jadi "1 dari 2 pelajaran". Dengan 3 pelajaran yang ada sekarang, target 4 dan 5 belum bisa tercapai sampai M7.

**Cara coba bagian 2:** selesaikan ketiga pelajaran HTML, lalu ketuk "Buka kotak hadiah" di ringkasan (atau "Kotak hadiah" di Jalur). Ketuk "Pakai tema ini", lalu ulang pelajaran yang punya editor kode untuk melihat warnanya.

**Cara coba bagian 3:** isi nama di Pengaturan, lalu lihat Beranda. Nyalakan pengingat, izinkan notifikasinya, dan pilih jam beberapa menit dari sekarang. Target hari itu harus belum tercapai, kalau sudah pengingatnya baru muncul besok. Tutup aplikasinya dan tunggu; notifikasinya bisa telat sampai sekitar satu jam. Di HP Infinix notifikasinya belum bisa muncul selama aplikasi ditutup (lihat "Belum").

## Pengaturan baru dan tema aplikasi (berjalan, branch `settings-pages`)

**Sudah:** Pengaturan berisi tiga baris (Akun, Belajar, Tampilan) yang masing-masing membuka halamannya. Di Tampilan ada tema aplikasi: Ikut HP, Terang, atau Gelap. 495 tes lolos.

Sudah dicek di HP: halaman depan, Belajar, Tampilan, ganti ke tema Terang, dan tombol kembali.

Sudah direview subagent bersama halaman Hadiah.

**Belum:** huruf besar belum dicek di HP.

**Cara coba:** buka Pengaturan, ketuk Tampilan, lalu pilih Terang. Warnanya langsung berubah dan tetap sama setelah aplikasi ditutup dan dibuka lagi.

## Halaman Hadiah dan menu ikon (berjalan, branch `rewards-page`)

**Sudah:** tab Hadiah berisi tiga stiker streak (7, 30, dan 100 hari), pelindung streak, dan kotak hadiah semua bab. Stiker tetap ada walau streaknya putus. Menu bawah sekarang cuma ikon, dan nama tab muncul di tab yang sedang dibuka. Sudah direview subagent, dan temuannya dibereskan.

Sudah dilihat di HP dalam mode gelap.

**Cara coba:** ketuk ikon kado di menu bawah, atau geser dari Jalur. Ketuk "HTML dasar" untuk membuka halaman kotaknya.

## Ganti email (berjalan, branch `change-email`)

**Sudah:** halaman "Ganti email" di Pengaturan > Akun. Kode dari email lama diminta dulu, lalu kode dari email baru. Kalau aplikasinya tertutup di tengah jalan, langkahnya dilanjutkan. Baris "Nomor HP" bertulisan "Segera hadir".

**Belum:** percobaan sungguhan dengan dua email, ditunda pemilik karena Supabase menolak setelah terlalu sering minta kode. Tombol kirimnya sekarang menunggu dulu. Pengaturan Supabase sudah benar: kode masuk ke email lama dan baru. Kode sudah direview Opus: dua temuan penting (salah lapor berhasil setelah kirim ulang yang putus, dan sesi kedaluwarsa yang tidak diperbarui) sudah diperbaiki dan dites.

**Cara coba:** Pengaturan > Akun > Ganti email. Isi email kedua, lalu ketik kode dari kedua kotak masuk.

## Pelindung streak dan XP dobel (berjalan, branch `streak-rewards`)

**Sudah:** tiap kotak bab memberi satu pelindung streak. Stiker 7, 30, dan 100 hari memberi XP dobel 30 menit, 1 jam, dan 2 jam, yang berlaku 1, 3, dan 7 hari. XP dobel dinyalakan sendiri di Hadiah, dan ringkasan pelajaran menulis "+20 XP, dobel".

**Belum:** dicoba di HP pemilik.

**Cara coba:** buka kotak HTML dasar, lalu lihat jumlah pelindung di Hadiah. Tombol "Mulai XP dobel" baru muncul setelah streak 7 hari.

## Kelas dan roadmap (berjalan, branch `classes-roadmaps`)

**Sudah:**
- Tab Kelas di menu bawah, urutan kedua: cari kelas, buka isinya di tempat, lalu mulai pelajaran tanpa memilih roadmap.
- Kotak "Roadmap: Fullstack" di atas Jalur. Basic Programming, Frontend, Database Administrator, dan UI/UX bertanda "Segera hadir", begitu juga kelas React.
- Kata "bab" di layar jadi "kelas".

**Dicoba pemilik di HP** (2026-12-24): sudah cocok.

**Cara coba:** buka Kelas, ketik "html", lalu ketuk kelasnya. Setelah itu buka Jalur dan ketuk kotak roadmap.

## Beranda sebagai dashboard (berjalan, branch `home-dashboard`)

**Sudah:**
- Isinya dari atas: pelajaran berikutnya, baris XP dobel kalau ada yang siap dipakai, "Minggu ini" dengan tujuh ubin hari, lalu kelas yang sedang jalan.
- Streak, total XP, dan jumlah pelindung streak pindah ke "Minggu ini". Hari yang ditutup pelindung bertanda perisai.
- Daftar kelas lain dihapus dari Beranda, karena sudah ada di Kelas dan Jalur.
- Dicek di HP kedua (OPPO CPH2577, Android 15), mode terang: semua tab, pencarian di Kelas, dan pelajaran 1 sampai selesai dengan satu jawaban salah. Sesudahnya ubin hari ini terisi dan Hadiah menghitung streak 1 hari. Pengingat juga muncul di HP ini walau aplikasinya ditutup (rinciannya di `DECISIONS.md`).
- Di layar OPPO yang lebih tinggi, judul Kelas dan Jalur menggantung di tengah dan bergeser waktu isinya berubah. Sekarang selalu mulai dari atas.
- Dicek di Infinix (Android 16), mode gelap dan terang: semua tab, lalu soal token, susun baris, dan editor kode di pelajaran 2 dan 3. Lima hal dibetulkan:
  - Di baris kode yang panjang, kursornya tertutup ujung yang memudar setelah tombol simbol ditekan, dan baris baru dari Enter tidak kelihatan.
  - Tulisan "Pengaturan" di menu bawah menempel ke tepi layar.
  - Tombol navigasi HP hampir tidak kelihatan kalau aplikasinya terang dan HP-nya gelap.
  - Kursor dan blok pilihan di editor tetap merah bata walau tema editornya sudah diganti.
  - Kata bawaan Flutter masih bahasa Inggris, misalnya "Copy" di menu saat teks ditahan, dan pembaca layar diberi tahu bahwa teks aplikasinya bahasa Inggris.
- Empat hal kecil dari review sudah dibereskan: "Pengaturan" tetap satu baris saat "teks tebal" di HP menyala, menu Potong/Salin/Tempel menutup saat tombol simbol diketuk, bahasa Indonesia di layar memuat dan layar gagal ikut dites, dan satu komentar yang salah dibetulkan.
- 589 tes lolos.

**Belum:**
- Dicoba pemilik di HP.
- Masih dugaan: di Android 15 ke atas dengan tema terang, tombol navigasi HP mungkin kurang jelas saat ada dialog terbuka.

**Cara coba:** buka Beranda dan lihat "Minggu ini". Selesaikan satu pelajaran, lalu balik: ubin hari ini terisi.

## M6: lapor salah dan baris simbol (selesai, branch `m6-report`)

**Sudah:**
- Tombol "Lapor" di kanan atas tiap soal. Panelnya berisi empat pilihan (Jawabanku harusnya benar, Soalnya membingungkan, Ada salah ketik, Lainnya), kolom catatan yang boleh kosong, dan tombol "Kirim laporan". Jawaban terakhir ikut dikirim, dan panelnya memberi tahu.
- Kalau gagal terkirim, isinya tetap di layar dan bisa dicoba lagi.
- Tabel `error_reports` sudah ada di Supabase Kodelima. Pengguna cuma bisa mengirim, juga tanpa login: 20 laporan per akun dan 200 untuk semua tamu dalam 24 jam. Dicek ke server asli dari laptop: laporan tamu masuk, sedangkan membaca laporan dan memalsukan waktunya ditolak. Baris percobaannya sudah dihapus.
- Urutan baris simbol mengikuti bahasa soalnya. Untuk HTML mulai dari `< > / = " ' :`.
- Kode direview Opus: tidak ada temuan penting. Lima temuan kecil dibetulkan, satu dicatat di `DECISIONS.md`.
- 610 tes lolos.

- Dicek di HP (Infinix X6853), mode gelap dan terang: panel Lapor dengan keyboard terbuka, laporan dari akun yang masuk sampai ke server (barisnya sudah dihapus lagi), tombol Back menutup panel, dan urutan simbol di soal HTML.

**Belum dicek:** TalkBack (pembaca layar) di HP.

**Cara coba:** buka satu soal, ketuk "Lapor", pilih alasannya, lalu "Kirim laporan". Laporannya muncul di dashboard Supabase, menu Table Editor, tabel `error_reports`.

## Halaman Akun dan password (selesai)

**Sudah:** urutan nama, email, 2FA, nomor HP, lalu "Keluar" yang merah. "Ganti email" kecil dan berwarna bata. Password dipasang lewat "Atur password" di Akun, lalu bisa dipakai di layar Masuk. Kode email tetap bisa dipakai.

**Belum:** masuk dengan password sungguhan ke server belum dicoba di HP, karena butuh akun pemilik.

**Cara coba:** Pengaturan > Akun > Atur password. Keluar, buka Masuk, ketuk "Pakai password".

## Ikon dan kartu pelajaran (selesai)

**Sudah:** tiap kelas dan pelajaran punya ikon sendiri, ditulis di file isinya. Di Kelas dan Jalur, pelajaran tampil sebagai kartu di bawah kotak kelasnya. Pelajaran berikutnya diberi garis tepi warna bata, dan ikon pelajaran yang selesai jadi hijau. Ubin dan stiker tidak lagi ada di dua halaman itu; stikernya tetap di Hadiah.

**Sudah dicek di HP** (mode gelap).

**Cara coba:** buka Jalur, lalu ketuk pelajaran yang sudah selesai. Buka juga Kelas dan ketuk "HTML dasar".

## Bar roadmap di Beranda (selesai)

**Sudah:** kotak pertama di Beranda dibuka dengan bar kemajuan roadmap, lalu pelajaran berikutnya dan tombolnya. Ikon di sampingnya api kalau streaknya hidup, es kalau hari terakhirnya dijaga pelindung, dan api abu-abu kalau belum ada streak. Tulisan streak pindah ke situ dari "Minggu ini".

**Belum:** ikon es dan api abu-abu baru dilihat lewat gambar dari tes. Api dan barnya sudah dicek di HP.

**Cara coba:** buka Beranda, lalu selesaikan satu pelajaran. Barnya maju dan apinya menyala.

## Kalender belajar di Hadiah (selesai)

**Sudah:** tab Hadiah punya kalender per bulan. Tanggal yang ada pelajarannya berwarna hijau, dan kalau diketuk muncul daftar pelajarannya. Hari lain polos. Tombol panahnya berhenti di bulan pertama yang ada isinya dan di bulan ini.

**Sudah dicek di HP** (mode gelap).

**Cara coba:** buka Hadiah, gulir ke kalender, lalu ketuk tanggal hijau.

## Kelas HTML lengkap (selesai)

**Sudah:**
- 12 pelajaran HTML, dari "Apa itu HTML" sampai bagian-bagian halaman, lalu mini proyek halaman profil. Tiga pelajaran lama ditulis ulang.
- Contoh kode di penjelasan punya kotak "Hasilnya", jadi yang dibaca langsung kelihatan jadinya.
- Mini proyek menampilkan daftar "Yang harus ada" sejak awal, dan kodenya tersimpan di HP kalau ditinggal di tengah jalan.
- Tiga gambar bawaan (kucing, kopi, profil) untuk pelajaran gambar, karena kode pelajaran tidak bisa membuka internet.
- Contoh jawaban tiap soal kode dijalankan di Chromium sungguhan dan lolos cek. 644 tes lolos.

**Belum:** dicoba pemula sungguhan. Lama 5 menit per pelajaran masih perkiraan.

**Cara coba:** buka Jalur dan mulai dari pelajaran 4. Pelajaran yang sudah selesai tetap tercatat, tapi 1 sampai 3 isinya baru, jadi layak diulang. Di mini proyek, ketik sedikit, tutup, lalu buka lagi: ketikannya masih ada.

## Level, tingkatan, dan stiker (selesai)

**Sudah:**
- XP sekarang menaikkan level. Level punya nama tingkatan: Pemula, Perakit (level 3), Perajin (5), Pembangun (7), Arsitek (9). Levelnya tampil di Hadiah dan Beranda, dan ringkasan pelajaran memberi tahu waktu naik level.
- Halaman Stiker di Hadiah: 11 stiker, dikelompokkan dari Common sampai Mythic, lengkap dengan cara membukanya. Yang belum terbuka bergambar gembok.
- Foto profil dipilih dari stiker yang sudah terbuka, lalu tampil di Beranda dan Akun.

**Sudah dicek di HP** (mode gelap): halaman Hadiah, Stiker, dan Akun. Foto profil sekarang ikut ke akun, lihat bagian di bawah.

**Cara coba:** buka Hadiah, ketuk "Stiker", lalu ketuk satu stiker yang sudah terbuka. Balik ke Beranda: fotonya ada di samping judul.

## Kelas CSS dan JavaScript (selesai)

**Sudah:**
- CSS: 9 pelajaran, dari "Apa itu CSS" sampai "Pas di semua layar", lalu mini proyek landing page.
- JavaScript: 11 pelajaran, dari `console.log` sampai menambah elemen, lalu mini proyek to-do list. Di proyek ini aplikasinya mengetik dan mengetuk sendiri untuk mengecek.
- Totalnya sekarang 32 pelajaran dan 3 mini proyek, 470 XP. Tingkatan Arsitek (440 XP) bisa dicapai tanpa XP dobel.
- Soal CSS dan JavaScript menampilkan HTML yang diaturnya. JavaScript tanpa halaman cuma menampilkan konsol.
- Tiap contoh dan contoh jawaban dijalankan di Chromium sungguhan, begitu juga jawaban benar yang ditulis dengan cara lain dan jawaban salah yang gampang lolos.
- Bagian 1 sampai 7 direview Opus: tidak ada data yang hilang atau bocor. Temuannya soal cek yang terlalu longgar atau terlalu ketat, beberapa kalimat materi yang keliru, dan kalender yang masih memakai tanggal lama setelah progres dihapus. Semuanya dibetulkan, kecuali yang ada di "Belum".
- 670 tes lolos.

**Belum:**
- Dicoba pemula sungguhan, terutama mini proyek CSS, karena ketikannya paling banyak. Di HP baru dilihat tampilannya, belum dikerjakan sampai selesai.

**Cara coba:** buka Kelas, ketuk "CSS dasar" atau "JavaScript dasar". Kelas selain HTML butuh masuk akun.

## Cek di HP, foto profil, dan konfirmasi keluar (selesai)

**Sudah:**
- Bagian 1 sampai 7 dilihat di HP pemilik, mode gelap.
- Foto profil ikut ke akun, jadi tetap ada setelah ganti HP.
- Geseran jari yang mulai dari kotak hasil sekarang menggulir pelajaran. Kotaknya baru ikut bergulir kalau isinya lebih panjang dari kotaknya.
- Keluar sebelum selesai ditanya dulu, lengkap dengan akibatnya: pelajaran, mini proyek, aplikasi (selama target hari ini belum tercapai), ganti email, password, masuk akun, dan laporan yang belum dikirim.
- Semua kotak konfirmasi muncul dengan animasi pop, dan langsung tampil kalau animasi dimatikan di HP.
- Di Beranda, bar roadmap dibesarkan, sedangkan judul, isi, dan tombol pelajaran di bawahnya dikecilkan.

**Belum:** foto profil dicoba di dua HP sungguhan. Yang sudah dites: aturan database dan sinkronnya lewat tes.

**Cara coba:** buka satu pelajaran lalu ketuk tombol tutup. Lalu di Beranda, tekan tombol kembali HP.

## Kelas, roadmap, dan Beranda baru (selesai)

**Sudah:**
- Kelas tampil sebagai kartu, dua per baris. Ketuk satu kartu untuk membuka halaman kelasnya.
- Jalur meminta memilih roadmap dulu waktu pertama dibuka, lewat kartu. Setelah itu ada "Ganti roadmap" di kanan judulnya, dan isinya dibagi jadi bagian bernomor ("1. Dasar web").
- Beranda punya "Terakhir dipelajari" dan "Kelas baru". Belajar dari roadmap memunculkan roadmapnya, belajar dari Kelas memunculkan kelasnya.
- Foto profil bulat, dan di Beranda pindah ke kanan.

**Belum:** foto bulatnya belum dilihat di HP, karena di akun pemilik belum ada foto yang dipilih.

**Cara coba:** buka Kelas, ketuk "CSS dasar", buka satu pelajaran lalu keluar. Di Beranda, kartu "CSS dasar" ada di "Terakhir dipelajari".

## Kartu, garis progres, dan gerak (selesai, 2026-12-25)

Rancangannya di `docs/superpowers/specs/2026-12-25-cards-and-motion-design.md`.

- Kartu dan tombol lebih membulat. Menu bawah punya pil yang bergeser ke tab yang dibuka.
- Jalur menampilkan satu kartu per kelas, dengan garis di kirinya yang terisi sesuai pelajaran yang selesai.
- Kartu kelas membesar jadi halaman kelas: judul, deskripsi, kemajuan, daftar pelajaran, dan tombol "Mulai belajar" atau "Lanjutkan belajar". Tarik ke bawah untuk menutup.
- Angka dan bar kemajuan naik bareng. Badge memantul di tab Hadiah kalau ada yang siap dibuka, dan di kelas baru.
- Aplikasi dibuka dengan "Kodelima" yang diketik. Kalau memuatnya lama, kerangka halaman muncul dulu.
- Dari tes pemilik (2026-12-25): "Kodelima" sekarang terlihat diketik waktu dibuka dari ikon, nama tab pas di dalam pilnya, efek tekan terasa di semua tombol walau diketuk cepat, keluar akun ditanya dulu, dan tab Kelas punya titik kalau ada kelas baru.
- Foto profil di Beranda membuka halaman Akun. Kalau belum ada foto, yang tampil ikon orang.

## Kunci pelajaran dan ujian lompat kelas (selesai, 2026-12-26)

Rancangannya di `docs/superpowers/specs/2026-12-25-locks-and-skip-exam-design.md`.

- Pelajaran terbuka satu per satu, dan yang sudah selesai tetap terbuka. Dari Jalur, kelas berikutnya menunggu kelas sebelumnya selesai atau lulus ujian. Dari tab Kelas, tiap kelas berdiri sendiri.
- Yang terkunci punya ikon gembok. Kalau diketuk, muncul apa yang harus selesai dulu dan tombol ke sana.
- "Sudah bisa? Ambil ujian" ada di halaman kelas yang dibuka dari Jalur: 10 soal acak, lulus kalau benar minimal 8, boleh diulang, tanpa XP.
- Kelulusan ikut ke akun lewat tabel baru `class_skips`. Pengguna lain tidak bisa membacanya (dites di database).

**Cara coba:** di Jalur, buka CSS dasar dan ketuk pelajarannya. Lalu buka HTML dasar dan ambil ujiannya. Kalau lulus, itu tercatat di akunmu.

## Koleksi, keping, dan toko (selesai, 2026-12-26)

**Sudah:**
- Tab Hadiah ganti nama jadi Koleksi. Di dalamnya ada Hadiah (isinya sama seperti dulu) dan Toko.
- Keping didapat dari pelajaran baru (5 sampai 15), mini proyek (20 sampai 40), dan target harian (5, sekali sehari). Pelajaran yang sudah selesai sebelum fitur ini ada ikut dibayar.
- Toko berisi 4 stiker, 2 tema editor, dan 3 bingkai foto. Semuanya bisa dilihat dulu dalam ukuran besar sebelum dibeli.
- Layar selesai pelajaran menulis berapa keping yang didapat. Waktu offline, layar itu bilang kepingnya menyusul.
- Tamu bisa melihat isi toko, dan kepingnya masuk begitu dia masuk ke akun.
- Setelah dicoba pemilik (2026-12-26): Hadiah dan Toko sekarang bergeser ke samping seperti tab bawah, dan angka yang naik diperlambat dari 0,3 jadi 1 detik. Dua bug dari perubahan itu juga sudah beres: warna di sakelar Hadiah dan Toko tidak lagi keluar dari garisnya, dan angka menghitung lagi tiap kali layarnya dibuka.

**Tabel baru di Supabase** sudah terpasang, dan aturan aksesnya sudah dites di sana. Yang belum dites: dua HP yang membeli di detik yang sama.

**Cara coba:** buka Koleksi, ketuk "Toko", lalu ketuk salah satu barang.

## Daftar menyatu dan sakelar kapsul (selesai, 2026-12-26)

- Pengaturan, Hadiah, Stiker, dan daftar pelajaran memakai daftar yang barisnya menyatu, mengikuti contoh dari pemilik.
- Sakelar Hadiah dan Toko serta target harian berbentuk kapsul yang bergeser.
- Tema aplikasi dipilih lewat tiga kartu dengan gambar kecil. Baris pengingat tidak lagi mengecil waktu ditekan.
- Foto profil ada di kanan bawah.
- Dilihat di HP dalam mode gelap: Koleksi, Pengaturan, Belajar, Tampilan, dan halaman kelas.

## Profil, Beranda baru, stiker kelas, dan forum (berjalan)

Rancangannya sudah disetujui pemilik (2026-12-26): [profil dan Beranda](docs/superpowers/specs/2026-12-26-profile-dashboard-design.md). Dikerjakan berurutan.

1. **(selesai) Profil.** Tab kanan bawah sekarang Profil: foto besar, nama, arah belajar, deskripsi, stiker pilihan, pencapaian, roadmap, kelas, dan kalender yang pindah dari Koleksi. Pengaturan dibuka lewat ikon gerigi di kanan atas. Email cuma ada di halaman Akun. Kolom barunya sudah terpasang di Supabase dan aturannya sudah dites di sana.
2. **(selesai) Stiker kelas.** Enam stiker baru: HTML, CSS, dan JavaScript waktu kelasnya tamat, lalu Halaman profil, Landing page, dan To-do list dari mini proyeknya. Lihat di Koleksi, Stiker.
3. **(selesai) Beranda sebagai dashboard.** Lanjutan pelajaran, target, streak, hasil minggu ini, satu baris kabar, dan jalan cepat, semuanya di satu layar. Sudah dicoba di Infinix. Ikon forum dan "Tanya" dipasang di bagian 4.
4. **(selesai) Forum.** Bagian pertama selesai: aturan dan nama forum, Chat, Tanya, Project, lapor, blokir, dan hapus, semuanya memakai server sungguhan. Ikonnya ada di kanan atas Beranda. "Tanya" dari pelajaran juga selesai: ikon forum di kanan atas pelajaran mengirim pertanyaan beserta pelajaran, langkah, dan kode (kodenya bisa tidak ikut). Profil orang lain selesai: ketuk foto di chat atau nama di halaman pertanyaan. Satu foto per pertanyaan juga selesai: dikecilkan dan dibersihkan dari data lokasi di HP sebelum dikirim. Di Infinix, foto 7,7 MB berisi data lokasi jadi 154 KB tanpa data itu. Memilih dari galeri dan mengirim sungguhan belum dicoba. Cara menjaga forum ada di README.
5. **(selesai) Pengecekan ukuran di semua layar.** Audit 24 layar, lalu tujuh perbaikan yang disetujui pemilik: ikon gembok 24, bar kemajuan dan nama di stiker kelas lebih kontras di mode terang, pilihan target harian 48 di HP kecil, tulisan 12 jadi 13, judul Jalur sejajar tab lain, dan satu kalimat di Stiker yang terpotong. Ikon Target dan Streak (20) serta foto 48 dan 64 dibiarkan. TalkBack dan layar miring di HP asli belum dicek.

**Dicek di Infinix (mode gelap):** Beranda dan semua tombolnya, Profil, dan Ubah profil. Mode terang dicek dari gambar yang dirender di laptop.

**Permintaan pemilik (2026-12-26):** tiap bagian yang mengubah tampilan ditutup dengan daftar cek akhir ui-ux-pro-max dan hasilnya dilaporkan singkat. Di bagian 5, impeccable dipakai sekali untuk mengaudit semua layar. Kalau sarannya bentrok, DESIGN.md yang menang. Temuan di luar rancangan yang sudah disetujui ditunjukkan dulu ke pemilik.

**Hasil daftar cek Beranda dan stiker kelas:** diuji di HP kecil sampai tablet, posisi miring, teks 2x, tanpa animasi, mode terang dan gelap. Satu masalah ditemukan dan sudah dibetulkan: di teks besar, kata di kotak Target dan Streak terpotong, jadi sekarang keduanya ditumpuk. Dicatat untuk bagian 5: di layar 320 dengan teks 2x, kata "memakainya" di layar Stiker terpotong, dan bar kemajuan di mode terang kontrasnya 2,3 banding 1 (angkanya selalu tertulis di sebelahnya).

**Cara coba:** ketuk foto di kanan bawah, lalu "Ubah profil". Isi, ketuk "Simpan", lalu lihat hasilnya.

## Hasil tes pemilik (2026-12-25 malam)

- Lolos: pasang password, keluar, dan masuk dengan password. Ganti email juga lolos; email lama ditolak dan email baru bisa masuk.
- Selesai 2026-12-26: tombol jadi "Ganti password" setelah dipasang, password diketik dua kali dan dikonfirmasi kode email, tab dan ganti tema tidak patah lagi (diukur di Infinix), menu bawah baru.
- Diuji pemilik di HP 2026-12-26, semuanya lolos, termasuk ganti password dengan kode email.
- Bayangan kotak waktu memencet sudah dihilangkan di semua layar (2026-12-26).
- Cara mencoba: Pengaturan, Akun, "Ganti password"; lalu Pengaturan, Tampilan, pilih tema.

## Berhenti di sini (2026-12-25)

Keputusan untuk bagian yang belum dikerjakan. Isi roadmap sudah selesai.

**Keputusan pemilik:**
- Ujian lompat kelas (khusus roadmap): 10 soal dari kelas itu, lolos kalau benar minimal 8, boleh diulang, tanpa XP dan keping. Pelajaran terbuka satu per satu, dan yang sudah selesai tetap terbuka.
- Kelas berbayar pertama UI/UX, dibeli pakai keping dulu. Usul harganya 300.
- Iklan tetap ada, cuma video yang ditonton atas kemauan sendiri untuk 5 atau 10 keping. Aturan main nomor 1 dan bagian 14 di `CLAUDE.md` sudah diubah atas izin pemilik. AdMob membatasi iklan untuk aplikasi yang belum ada di toko aplikasi, jadi dikerjakan setelah rilis di Play Store.
- Forum ada di dalam aplikasi, bukan grup luar. Sebelumnya ditunda karena butuh moderasi, tombol lapor dan blokir, serta orang yang mengawasi. Itu perlu dirancang sendiri.

**Isi roadmap Fullstack (selesai, 2026-12-25):** empat bagian, yaitu "Sebelum menulis kode", "Dasar front end", "Front end lanjutan", dan "Dasar back end". HTML, CSS, dan JavaScript dasar bisa dibuka. 13 kelas lain dan seluruh bagian back end tampil "Segera hadir". Isi back end menyusul dari pemilik. Judul dan urutannya ditulis sendiri, bukan disalin dari silabus kelas lain. Daftarnya ada di `content/path.json`.

**Langkah berikutnya:** pengecekan ukuran di semua layar (nomor 5 di atas). Rancangan forum ada di `docs/superpowers/specs/2026-12-26-forum-design.md`. Iklan menyusul dengan rancangan sendiri.

## Visibilitas di Pengaturan (2026-12-27, selesai)

- Baris baru "Visibilitas" di Pengaturan: tombol "Akun privat" dan daftar pengguna yang diblokir (pindahan dari Aturan forum).
- Akun privat dijaga server lewat migrasi `20261226183527_private_accounts.sql`, sudah terpasang.
- Berikutnya, sudah disetujui: badge cuma dari kelas, foto profil karakter orang dengan tierlist, pilih foto di awal, badge kecil di Profil, popup, dan halaman hadiah waktu kelas selesai.

Cara coba: Profil, gerigi, Visibilitas. Nyalakan "Akun privat", lalu buka profilmu dari tulisanmu di forum.

## Hasil kelas (2026-12-27, selesai)

- Setelah pelajaran yang menamatkan kelas, ringkasannya punya satu tombol "Lihat hasil kelas". Isinya XP dan keping dari seluruh kelas, badge kelas, badge proyek, dan level sekarang, lalu tombol kotak hadiah.
- Belum: badge dan foto profil masih satu daftar bernama Stiker di Koleksi. Pemisahannya menunggu pemilik menilai empat contoh gambar karakter.

Cara coba: tamatkan satu kelas. Halamannya tidak muncul untuk kelas yang sudah tamat sebelumnya.

## Popup (2026-12-27, selesai)

- Sesudah pelajaran: naik level, streak 7/30/100 hari, dan badge proyek muncul dalam satu popup. Sesudah membeli: popup dengan gambar barangnya, sisa keping, dan pilihan "Pakai" atau "Nanti".

Cara coba: selesaikan pelajaran sampai level naik, atau beli satu barang di Toko.

## Daftar tugas berikutnya

Dari draft ide pemilik (22 ide), urutannya disetujui 2026-12-25. Tiap bagian digabung ke `main` setelah semua tes lolos.

1. **(selesai) Halaman Akun:** urutan nama, email, nomor HP; label "Nama pengguna"; "Ganti email" kecil warna bata; "Keluar" merah; masuk dengan kode atau password; Google dan 2FA "Segera hadir".
2. **(selesai) Kelas dan Jalur:** ikon untuk tiap kelas dan pelajaran, menggantikan ubin kosong dan stiker di daftar; pelajaran jadi kartu di dua halaman itu.
3. **(selesai) Beranda:** bar kemajuan roadmap paling atas dengan ikon api atau es, menyatu dengan tombol lanjut belajar.
4. **(selesai) Kalender streak di Hadiah:** tanggal yang ada kegiatannya bisa diketuk untuk melihat pelajarannya.
5. **(selesai) M7 bagian HTML:** pelajaran lengkap dan mini proyek halaman profil.
6. **(selesai) Level, tingkatan, dan stiker:** fungsi XP, level dengan nama tingkatan, daftar stiker per kelangkaan (yang sudah dan belum terbuka), foto profil dari stiker.
7. **(selesai) M7 bagian CSS dan JavaScript.**
8. **(selesai) Toko dan hadiah baru.** Yang sudah dia pilih (2026-12-25): jual stiker, tema editor, dan nanti kelas berbayar; ada mata uang sendiri yang didapat dari menyelesaikan pelajaran, jadi XP dan level tidak berkurang; tabnya ganti nama jadi Koleksi dan "Hadiah" jadi satu kategori di dalamnya; mata uangnya Keping dan tidak bisa dibeli pakai uang asli; hadiahnya acak; harga dan jumlah dasarnya disetujui (10 per pelajaran, 30 per proyek, stiker 50 sampai 150, tema 150); border foto profil ikut dijual; kelas berbayar tetap dibuat, contohnya UI/UX. Rinciannya di "Berhenti di sini".
9. **M8:** pengingat di Infinix, APK, landing page.

**Ditunda, tetap dicatat:**
- Leaderboard: fitur sosial di luar MVP, dan XP dihitung di HP sehingga gampang dicurangi. Butuh hitungan di server dan nama pengguna yang unik.
- Diskusi global: butuh moderasi, tombol blokir, dan orang yang mengawasi.
- Nama pengguna yang unik (seperti @rani): baru perlu kalau ada fitur sosial.
- Unggah foto profil sendiri: butuh penyimpanan foto dan moderasi. Sementara pakai stiker.
- Masuk dengan Google dan layanan lain, serta 2FA: di layar bertanda "Segera hadir".

## Cara coba di HP

1. Colok HP (USB debugging nyala), lalu `flutter run --dart-define-from-file=.env` di folder proyek.
2. Di Beranda, ketuk "Lanjutkan pelajaran", kerjakan sampai "Cukup untuk hari ini!", lalu "Balik ke beranda". Ubin pertama terpasang dan XP jadi 10.
3. Tutup aplikasinya lalu buka lagi: progresnya masih ada.
4. Pelajaran 2, soal terakhir: isi kotak kosong dengan mengetuk potongan. Coba salah dulu, lalu ketuk "Minta petunjuk".
5. Pelajaran 3, soal kedua dari akhir: susun baris kodenya. Satu baris adalah pengecoh dan tidak dipakai.
6. Di soal yang sama, tahan sebuah baris sebentar sampai HP bergetar, lalu seret ke kotak jawaban. Garis berwarna menunjukkan tempat baris akan jatuh.
7. Soal berikutnya: tulis kodenya, buka tab Hasil untuk melihat halamannya, lalu ketuk "Cek jawaban". Coba hapus satu tag penutup dan lihat apa yang berubah.

## Catatan untuk M8

- Web cuma landing page dengan tombol download APK (keputusan pemilik, 2026-12-24). Buat dengan HTML dan CSS biasa; pemilik bisa ikut membuat sebagian buat latihan.
- Google mulai mewajibkan verifikasi developer. APK yang di-download langsung belum kena sekarang, tapi [aturannya meluas ke seluruh dunia pada 2027](https://developer.android.com/developer-verification/guides/faq.md.txt). Akun terbatas gratis tanpa KTP untuk maksimal 50 perangkat; akun penuh US$25 dengan verifikasi identitas. Membuat akunnya langkah pemilik.
- Cek sebelum rilis: orang lain mendaftarkan email korban dengan password lewat API, lalu korban masuk pakai kode. Pastikan password buatan orang itu tidak ikut berlaku.

## Butuh dari pemilik

- Kerjakan kelas HTML di HP dan ketuk "Lapor" kalau ada soal yang bikin bingung.
- Coba beli satu barang di Toko dengan akun sendiri. Claude tidak mencobanya di HP, karena pembelian tidak bisa dibatalkan.

Proyek Supabase untuk M4 sudah dibuat pemilik (`Kodelima`, region Seoul). Proyek lain di akun yang sama berisi data toko online, jadi jangan disentuh.
