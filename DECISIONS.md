# Keputusan

Keputusan yang tidak tertulis di `CLAUDE.md`, dengan alasannya. Terbaru di bawah.

## M0

- **Stack Flutter, bukan Expo.** Alasan dan pilihan lain ada di `docs/superpowers/specs/2026-12-21-flutter-stack-design.md`.
- **Org `com.kodelima`.** Jadi ID aplikasi Android `com.kodelima.kodelima`. Bisa diganti sebelum rilis Play Store.
- **Platform cuma `android` dan `web`.** iOS di luar MVP (bagian 14) dan butuh Mac, jadi folder `ios/` belum dibuat.
- **Library `go_router`.** Navigasi berbasis URL, wajib menurut `CLAUDE.md` bagian 4.
- **Library `material_ui`, bukan `package:flutter/material.dart`.** Sejak Flutter 3.47, widget Material dipindah ke paket `material_ui` dan impor lama ditandai usang. Template `flutter create` sudah memakainya.
- **Satu `PlaceholderScreen` untuk semua rute.** Isinya cuma judul. Tiap milestone mengganti layarnya dengan yang asli. Gaya UI ditentukan di M0b.
- **URL pakai hash (`/#/path`).** Bawaan Flutter web. Refresh di alamat mana pun tetap jalan di hosting statis tanpa aturan rewrite. Bisa dipertimbangkan ulang di M8.
- **ID pelajaran bergaris miring ditunda ke M1.** ID seperti `html-basics/01-what-is-html` belum cocok dengan rute `/lesson/:id`. Sekarang alamat itu menampilkan "Halaman nggak ketemu" (dikunci di tes).
- **`KodelimaApp` pakai `StatefulWidget`.** Router dibuat sekali, tidak dibuat ulang tiap rebuild.
- **Lokasi alat:** Java 17 lewat pacman, Flutter di `~/development/flutter`, Android SDK di `~/Android/Sdk` (tanpa Android Studio).
- **Emulator `codagame_pixel`** (Pixel 7, Android 36, x86_64 dengan KVM) untuk uji Android tanpa HP. Pemilik belum punya kabel data.

## M0b

- **Gaya UI "Lantai tegel".** Detail di `DESIGN.md` dan `docs/superpowers/specs/2026-12-21-ui-style-design.md`.
- **Mode antislop: 1 (dicek saat membuat UI).** Dipilih pemilik.
- **Font Lexend dibundel, tanpa paket `google_fonts`.** `google_fonts` mengunduh font saat aplikasi jalan, jadi gagal waktu offline. Lisensi OFL ikut terdaftar di halaman lisensi aplikasi.
- **Warna di `Palette` (ThemeExtension).** Satu tempat untuk semua warna, terang dan gelap.
- **Tiga warna gelap ditentukan sendiri** (ubin kosong `#303A34`, bingkai ubin berikutnya `#D98A6E`, motif `#C9A15A`), karena spec belum mengaturnya. Lolos tes kontras.
- **Efek tekan `InkRipple`, bukan sparkle bawaan Android.** Sparkle termasuk efek yang dilarang desain.
- **Tombol utama = `FilledButton` yang ditema, tanpa widget pembungkus.** Tidak ada perilaku tambahan yang perlu dibungkus.
- **Menu bawah lewat `ShellRoute`** untuk `/`, `/path`, `/settings`. Layar pelajaran tanpa menu.
- **Tombol "Lanjutkan pelajaran" pakai `push`.** Dengan `go`, tombol back di layar pelajaran menutup aplikasi (ketemu saat dicoba di HP).
- **Beranda pakai data contoh** (`lib/screens/home_demo_data.dart`) sampai progres asli ada di M1 dan M5.
- **Label "Lanjut dari kemarin" dihapus dari sketsa.** Pola label di atas judul dilarang impeccable, dan "kemarin" belum ada datanya. Nama bab pindah ke baris keterangan.
- **Lantai ubin maksimal 360 px lebar,** supaya di layar komputer tidak mengalahkan tombol Lanjutkan.
- **Animasi ubin baru ditunda** sampai ada kejadian "pelajaran selesai" (M1/M5).
- **Uji Android di HP pemilik (Infinix X6853) lewat kabel,** bukan emulator lagi.

## M1

- **Library `shared_preferences`.** Pemilik memilih progres disimpan di HP mulai M1, supaya bisa belajar dari hari ke hari sebelum ada akun. Isinya cuma daftar ID pelajaran yang selesai. Di M4 diganti atau digabung dengan Supabase (lihat `PROGRESS.md`, "Catatan untuk M4").
- **Rute pelajaran `/lesson/:chapterId/:lessonId`.** ID pelajaran tetap pakai garis miring (`html-basics/01-what-is-html`).
- **Markdown versi kecil buatan sendiri:** paragraf, `**tebal**`, dan `` `kode` ``. Paket markdown resmi Flutter sudah dihentikan, dan isi pelajaran tidak butuh lebih dari itu.
- **Kelas `LessonStep`, bukan `Step`.** Nama `Step` bentrok dengan widget bawaan Material.
- **Warna benar `#3D6B4A`/`#9CC9A7` dan salah `#A23E2C`/`#EE9A85`** (terang/gelap). Lolos AA. Umpan balik selalu teks plus ikon, bukan warna saja.
- **Menutup pelajaran di tengah tidak menyimpan apa pun.** Satu pelajaran cuma 3 sampai 5 menit.
- **Streak belum ditampilkan** sampai M5. Angka palsu dilarang. XP tampil karena dihitung dari pelajaran yang benar-benar selesai.
- **Pilihan jawaban terkunci setelah benar,** supaya hasilnya tetap terbaca.
- **Bab tanpa pelajaran tampil "Segera hadir".**
- **`TextButton` ditema kotak radius 6 dan minimal 48 dp.** Bentuk bawaannya pil, dilarang desain.

## M2

- **Latihan cukup diketuk, tanpa seret.** Seret di layar kecil gampang meleset, dan `CLAUDE.md` minta bisa selesai hanya dengan ketukan.
- **Petunjuk baru ditawarkan setelah salah sekali** (pilihan pemilik). Tiap ketukan "Minta petunjuk" membuka satu petunjuk. Gratis, tanpa potong XP. Petunjuk direset di langkah berikutnya.
- **Soal susun tidak boleh dibuka dalam urutan yang sudah benar**, juga kalau ada baris pengecoh. Baris yang tidak dipakai jawaban dilewati saat mengecek urutan awal. Konten ditolak kalau semua urutan dari baris yang dipakai dianggap benar.
- **Setelah Cek atau Minta petunjuk, layar menggulir ke pesan di bawah.** Di HP kecil pesan itu bisa ada di luar layar. Isi langkah sekarang dibangun sekaligus (bukan `ListView`) supaya bisa digulir ke sana, dan tiap langkah mulai dari atas.
- **Baris soal susun bisa diketuk atau ditahan lalu diseret** (permintaan pemilik). Ketuk tetap ada supaya semua soal bisa selesai hanya dengan ketukan, dan TalkBack tetap memakai ketuk.
- **Baris baru bisa diseret setelah ditahan 300 ms.** Kalau lebih cepat, usapan untuk menggulir layar ikut mengangkat baris.
- **Efek pantul saat baris masuk dipertahankan.** Pemilik memutuskannya setelah masa percobaan (2026-12-22). Mati kalau HP minta animasi dikurangi.
- **Petunjuk berdiri sendiri.** Pemutar pelajaran tidak punya tombol kembali, jadi petunjuk tidak boleh menyuruh melihat "penjelasan tadi". Soal yang butuh contoh menampilkan kodenya sendiri lewat field `code` opsional di pilihan ganda.
- **Kotak kode yang bisa digeser diberi garis geser dan ujung kanan yang memudar**, supaya pemula tahu masih ada kode di kanan.
- **Baris susun dan potongan isian diacak tiap kali soal dibuka** (pilihan pemilik). Urutan acak yang kebetulan sudah benar diacak ulang.
- **Potongan isian tidak habis dipakai:** satu potongan bisa mengisi beberapa kotak (misalnya `h1` pembuka dan penutup).
- **Isian dicocokkan dengan daftar `accepted` sampai sandbox ada di M3.** Karena potongannya diketuk, spasi dan tanda kutip tidak mungkin beda. Isian kode pindah ke `checks` di M3.
- **Baris kode panjang di potongan ketuk turun ke baris baru di spasi,** bukan digulir ke samping, supaya semua potongan tetap kelihatan di layar 320 px.
- **Pelajaran 2 dan 3 jadi 4 menit** setelah ditambah soal isian dan susun baris.

## M3

- **Library `webview_flutter` dan `web`.** Keduanya sudah disebut di `CLAUDE.md` bagian 9. `webview_flutter` menjalankan kode pengguna di Android, `web` membuat iframe di browser.
- **Loop tanpa akhir dihentikan dari dalam.** Di Firefox, loop di dalam iframe membekukan seluruh aplikasi, jadi pengatur waktu di luar tidak sempat jalan. Harness menyisipkan pemeriksaan waktu di syarat tiap loop.
- **`web/index.html` melarang iframe membuka alamat lain** (`frame-src 'none'`). CSP di dalam sandbox tidak mencegah kode pindah halaman.
- **Check tambahan `tagsClosed`** (disetujui pemilik). Browser membetulkan tag yang salah tanpa bilang: `<h1>Halo` tetap jadi judul. Tanpa check ini, soal tentang tag penutup bisa lolos walau tag penutupnya tidak ada.
- **Kode dan hasil dipisah jadi dua tab di HP** (pilihan pemilik). Mulai lebar 640 px keduanya berdampingan.
- **Hasil hanya jalan saat kelihatan.** Di web, tampilan yang disembunyikan tidak bisa menjalankan kode. Membuka tab Hasil langsung menjalankan kode terbaru.
- **Baris simbol muncul kalau editor sedang dipakai dan keyboard terbuka.** Di Android, menutup keyboard dengan tombol Back tidak melepas editor, jadi tombol Cek bisa hilang terus kalau patokannya cuma editor.
- **Font kode Atkinson Hyperlegible Mono,** dibundel (52 KB, lisensi OFL). Di web, `monospace` ternyata tampil sebagai huruf biasa. Font ini dibuat supaya `l`, `1`, `I`, `0`, dan `O` mudah dibedakan.
- **Sandbox yang gagal dimuat tidak dihitung salah.** Pengguna diminta mengecek sekali lagi.
- **Panel konsol paling tinggi 160 px** dan bisa digulir sendiri, supaya 200 baris log tidak mendorong hasil cek ke bawah.
- **`webview_flutter_platform_interface` ditambah untuk tes saja.** Paket ini sudah ikut terpasang bersama `webview_flutter`. Tes butuh WebView tiruan, karena bug "Mengecek..." di Android tidak terlihat oleh tes yang memakai sandbox tiruan.
- **Link `#` di preview digulir oleh harness,** tidak lewat alamat halaman. Pindah alamat bisa diblokir di Android, dan cara gulir bawaan browser ikut menggeser aplikasinya. Akibatnya `:target` di CSS tidak jalan di preview.

## M4

- **Library `supabase_flutter` 2.x.** Sudah disebut di `CLAUDE.md` bagian 4. Versi 3 masih prarilis (dicek 2026-12-23). Hanya `lib/supabase/supabase_backend.dart` yang memakainya, jadi pindah versi nanti cukup di satu file.
- **Login pakai kode, bukan link.** Link di email membuka browser, bukan aplikasinya.
- **Baru tabel `profiles` dan `lesson_progress`.** Empat tabel lain dibuat di milestone yang memakainya, supaya aturannya masih bisa berubah tanpa mengubah migrasi yang sudah jalan.
- **Baris `profiles` dibuat oleh aplikasi saat sinkron pertama,** bukan oleh trigger. Trigger butuh fungsi yang melewati Row Level Security.
- **Pelajaran yang sudah terkirim tidak bisa diubah atau dihapus pengguna.** Kalau dua perangkat menyelesaikan pelajaran yang sama, catatan yang pertama sampai yang dipakai.
- **Tes Row Level Security ada di `supabase/tests/rls.sql`,** dijalankan langsung di database lalu dibatalkan. Supabase lokal butuh Docker, yang terlalu berat untuk laptop ini.
- **Kunci publik bernama `SUPABASE_PUBLISHABLE_KEY`.** Kunci `anon` yang lama akan dihentikan Supabase.
- **Tanpa kunci di `.env`, aplikasi jalan sebagai tamu** tanpa tombol login, jadi proyek ini tetap bisa dicoba tanpa akun Supabase.
- **Tamu cuma dapat bab pertama.** Bab berikutnya membuka layar masuk dulu (`lib/logic/access.dart`). Tanpa kunci di `.env` semua bab terbuka, karena tidak ada cara untuk masuk.
- **Batas tunggu masuk 60 detik, data 15 detik.** Email kode kadang lama terkirim. Kalau sinkron yang kelamaan, tinggal dicoba lagi nanti.
- **Alamat email disimpan sebelum kodenya diminta.** Android bisa menutup aplikasi saat pengguna membuka email. Karena sudah disimpan, layar kode muncul lagi waktu aplikasinya dibuka.
- **Dua tab browser dengan akun yang sama belum saling tahu.** Kalau satu tab keluar, tab lainnya bisa menulis balik progres lama ke komputer itu. Dibiarkan dulu karena jarang terjadi dan datanya tetap milik akun yang sama.
- **`http` masuk `dev_dependencies`.** Tes memakainya untuk server Supabase palsu, supaya jawaban lambat dan token habis bisa ditiru tanpa internet. Paket ini sudah ikut terpasang lewat `supabase_flutter`.
- **Memori build Android dibatasi 3 GB** (`android/gradle.properties`). Bawaan Flutter 8 GB membuat laptop dengan RAM 11 GB kehabisan memori.
- **Java 21 untuk APK rilis.** Dengan Java 17, alat lint Android berhenti dengan error. Lint tetap menyala.
- **Nama diganti dari Codagame ke Kodelima (2026-12-24),** karena nama lama sudah dipakai orang lain. ID aplikasi Android ikut diganti, jadi HP menganggapnya aplikasi baru. Dokumen lama di `docs/superpowers/`, nama folder proyek di laptop, dan emulator `codagame_pixel` tetap memakai nama lama.
- **Tab Jalur dibuat di akhir M4** (disetujui pemilik). Layarnya terlewat dari pembagian milestone. Semua pelajaran boleh dibuka tanpa urut dan boleh diulang; XP tidak bertambah saat mengulang. Mini proyek tampil tapi baru bisa dibuka di M7.
- **Geser antar tab hanya di aplikasi HP** (permintaan pemilik). Rutenya memakai `StatefulShellRoute` dengan `PageView`; web tetap memakai `ShellRoute` lama sampai tampilan web dirancang ulang.
- **Editor kode di Android mengaku sebagai kolom alamat web.** Kolom biasa membuat Gboard mengoreksi kode (`wrold` jadi `world`). Mematikan saran kata membuat HP Infinix menganggapnya kolom password dan membuka "safe keyboard". Kolom alamat web tidak kena dua masalah itu. Tombol Enter dan spasi ganda diurus sendiri di `lib/widgets/code_editor.dart`. Keyboard buatan sendiri tidak perlu, karena simbol sudah ada di baris tombolnya. Baru dicoba dengan Gboard.
- **Fokus aplikasi Android, web cuma landing page** (keputusan pemilik, 2026-12-24). Sebelumnya tiap fitur harus dibuat dan dites dua kali. Akibatnya pengguna iPhone dan laptop belum bisa memakai Kodelima sampai ada versi iOS. Kode web dibekukan, tidak dihapus.
- **Buka tutup bab memakai widget sendiri** (`lib/widgets/unfold.dart`), bukan `ExpansionTile`. Bab dan pelajaran jadi bergerak sama, dan garis fokus serta bacaan pembaca layar tidak berubah. Status buka tutup tidak disimpan setelah aplikasi ditutup.

## M5

- **Satu tabel `lesson_activity` menggantikan `activity_days` dan `streak_freezes`** dari `CLAUDE.md` bagian 10 (opsi A, dipilih pemilik 2026-12-24). Isinya "pelajaran X dikerjakan tanggal Y, targetnya Z". Streak dan pelindungnya dihitung dari situ, jadi catatan dua HP yang sama-sama offline tinggal digabung.
- **Mengulang pelajaran dihitung untuk streak dan target,** tanpa menambah XP. Pelajaran yang sama di hari yang sama dihitung sekali.
- **Tanggal ikut jam HP.** Orang yang memajukan jam HP bisa mengakali streaknya sendiri. Dibiarkan, karena tidak ada yang dirugikan.
- **Bolong dua hari memakai dua pelindung** kalau dua-duanya tersimpan.
- **Data akun dibaca dulu, baru dikirim.** Kalau dua HP punya target berbeda untuk pelajaran dan hari yang sama, yang lebih kecil tidak tertimpa.
- **Target yang belum terkirim tidak menahan tombol "Keluar".** Yang ditahan cuma pelajaran, karena target bisa dipilih lagi.
- **Isi kotak hadiah tetap per bab, tidak diacak** (disetujui pemilik 2026-12-24). Tiap kotak berisi satu tema editor dan satu stiker ubin, didaftar di `lib/logic/rewards.dart`. Server menyimpan satu baris per kotak yang sudah dibuka, dengan id bab sebagai id hadiahnya.
- **Untuk sekarang kotak terbuka setelah semua pelajaran di bab itu selesai.** Di M7 mini proyeknya ikut jadi syarat. Kotak yang sudah dibuka tidak terkunci lagi walau babnya ditambah pelajaran.
- **Tema yang sedang dipakai disimpan di HP saja.** Hadiahnya ikut akun, jadi di HP baru temanya tinggal dipilih lagi.
- **Server tidak memeriksa apakah babnya benar-benar selesai.** Orang yang mengakali aplikasinya cuma mendapat warna editor untuk dirinya sendiri.
- **Library baru: `flutter_local_notifications`** untuk pengingat (sudah disebut di `CLAUDE.md` bagian 6), dan `timezone` karena jadwalnya wajib memakai tipe waktu dari sana. Gara-gara ini aplikasi dibuat dengan Android SDK 37 dan "desugaring" (fungsi waktu Java yang baru dibuat jalan di Android lama).
- **Pengingat dijadwalkan satu per satu untuk 14 hari,** bukan satu yang berulang, supaya hari yang targetnya sudah tercapai bisa dilewati. Kalau aplikasi tidak dibuka 14 hari, pengingatnya berhenti sendiri.
- **Pengingat bisa telat sampai sekitar satu jam.** Android memberi jeda paling lama satu jam untuk alarm yang tidak tepat (terlihat di HP pemilik, 2026-12-24), biasanya lebih cepat kalau HP sedang dipakai. Jam yang tepat butuh izin alarm tambahan, dan itu tidak sepadan.
- **Di HP Infinix pengingatnya tidak muncul selama aplikasi tidak dibuka** (dites di HP pemilik, X6853, 2026-12-24). Sistem HP membekukan aplikasi beberapa detik setelah ditinggal dan menahan semua alarmnya. Pengingat jam 17.40 baru dikirim jam 17.47, saat aplikasinya dibuka. Waktu prosesnya dimatikan, jadwalnya hilang dari daftar alarm Android dan pengingat jam 17.50 tidak datang. Mengecualikan Kodelima dari penghemat baterai Android tidak menolong: pengingat jam 18.10 tetap ditahan dan baru dikirim jam 18.26, saat aplikasinya dibuka. Pengaturan "autostart" milik Infinix belum dicoba. Pemilik memilih membereskannya di akhir, sebelum rilis.
- **Di OPPO CPH2577 (Android 15) pengingatnya muncul walau aplikasi ditutup** (dites 2026-12-24, tanpa mengubah pengaturan baterai atau autostart). Dengan aplikasi di latar belakang, pengingat jam 23.45 muncul 23.45.39. Sesudah aplikasinya digeser dari daftar aplikasi terbaru, prosesnya mati tapi 14 jadwalnya tetap ada, dan pengingat jam 23.55 muncul 23.55.11. Di Infinix jadwalnya hilang pada langkah yang sama, jadi penyebabnya kemungkinan besar sistem HP itu, bukan kode pengingatnya. Tesnya dilakukan sambil dicas dan layar menyala. HP yang ditinggal semalaman atau habis dinyalakan ulang belum dites.
- **Pengingat yang tidak dibuka hilang sendiri setelah 12 jam,** supaya tidak menumpuk. Di Android 7 waktu habis ini tidak didukung, jadi di sana baru bersih saat aplikasi dibuka. Kalau HP mati beberapa hari, pengingat yang terlewat bisa muncul sekaligus saat HP dinyalakan. Dibiarkan.
- **Pengaturan pengingat milik HP, tidak ikut akun,** dan terhapus saat keluar. Kolom `profiles.reminder_time` jadi tidak dipakai.
- **Nama mengikuti aturan target harian:** yang baru diganti di HP menang, dan nama yang belum terkirim tidak menahan tombol "Keluar".
- **Pengaturan dipecah jadi halaman per kategori** (opsi C, dipilih pemilik 2026-12-24): Akun, Belajar, Tampilan. Halaman depannya cuma ringkasan, dan semua pengaturan lama tetap ada.
- **Tema aplikasi disimpan di HP, terpisah dari progres** (`lib/store/app_theme_store.dart`), jadi tetap berlaku setelah keluar akun. Layar pembuka dari Android masih mengikuti tema HP, karena muncul sebelum aplikasinya jalan.
- **Hadiah jadi tab sendiri** (opsi A, dipilih pemilik 2026-12-24), berisi stiker streak dan semua kotak bab.
- **Menu bawah cuma ikon, teksnya hanya di tab yang dibuka** (keputusan pemilik, 2026-12-24). Urutannya Beranda, Kelas, Jalur, Hadiah, Pengaturan. Pembaca layar tetap menyebut nama semua tab.
- **Stiker streak dihitung dari streak terpanjang di catatan belajar,** jadi tidak butuh tabel baru di server dan tidak hilang saat streak putus. Angka terpanjangnya juga diingat di HP, karena catatan lama yang telat masuk dari HP lain bisa mengubah hitungan pelindung dan memendekkan streak. HP lain menghitung sendiri, jadi dalam kasus langka itu stikernya bisa berbeda.
- **Ganti email memakai dua kode, email lama lalu email baru** (disetujui pemilik 2026-12-24), lewat "Secure email change" bawaan Supabase. "Kirim ulang" membuat dua kode baru, jadi langkahnya mulai lagi dari email lama. Orang yang kehilangan email lamanya belum punya jalan keluar di aplikasi; nomor HP untuk itu ditandai "Segera hadir".
- **Pelindung streak dari kotak bab dan XP dobel dari stiker streak** (disetujui pemilik 2026-12-24). Waktu kotak dibuka dan waktu XP dobel dinyalakan disimpan di tabel `rewards` yang sudah ada, dengan id `xp-week`, `xp-month`, dan `xp-hundred`. Tidak ada migrasi. Pelindung dan total XP dihitung dari catatan itu.
- **Kalau dua HP menyalakan XP dobel yang sama atau menyelesaikan pelajaran yang sama,** waktu di akun yang dipakai, supaya total XP-nya sama.
- **Catatan belajar yang telat masuk dari HP lain bisa memajukan hari stikernya didapat,** jadi XP dobel yang belum dinyalakan bisa langsung lewat. Jarang terjadi, dan mencegahnya butuh menyimpan harinya.
- **Kotak yang belum terkirim hilang saat keluar akun.** Kotaknya bisa dibuka lagi, tapi pelindungnya jadi berlaku mulai hari itu.
- **Orang yang dapat stikernya sebelum fitur ini ada bisa mendapati XP dobelnya sudah lewat.** Dibiarkan, karena belum ada pengguna lain.
- **Tombol kirim kode di Ganti email mati selama masa tunggu,** termasuk setelah Supabase menjawab "terlalu sering". Permintaan yang pasti ditolak tidak perlu dikirim.
- **Kelas adalah satu topik utuh, roadmap adalah daftar kelas** (disetujui pemilik 2026-12-24). Tiga bab yang ada jadi kelas pertama. Di layar "bab" jadi "kelas"; di kode namanya tetap `Chapter`, dan id serta foldernya tidak diubah supaya progres lama aman.
- **Roadmap dan kelas yang belum ada isinya ditulis di `content/path.json`.** Baru Fullstack yang bisa dibuka, jadi pilihan roadmap belum disimpan.
- **Teks menu bawah tidak ikut membesar, dan disembunyikan di layar yang lebih sempit dari 360,** karena dengan lima tab kata "Pengaturan" patah jadi dua baris. Ikon dan nama untuk pembaca layar tidak berubah.
- **Pencarian di Kelas menampilkan kelas dengan kata cocok terbanyak kalau tidak ada yang memuat semua ketikan.** "belajar html" dan "js" jadi ketemu. Risikonya, pencarian seperti "bikin kue" ikut menampilkan kelas yang memuat kata "bikin".
- **Beranda jadi dashboard "hari ini dan minggu ini"** (opsi A, dipilih pemilik 2026-12-24). Hari bolong tampil sama dengan hari yang belum datang, supaya tidak terasa ditegur. Minggu sebelumnya dan XP dobel yang sedang jalan tidak ditampilkan; yang kedua ada di Hadiah.
- **Nama hari di "Minggu ini" tidak ikut membesar dengan ukuran huruf HP.** Tujuh nama berbagi lebar layar, dan di layar 320 "Kam" sudah memenuhi ubinnya.
- **Lapisan bawaan Android di belakang tombol navigasi HP dimatikan** (`systemNavigationBarContrastEnforced: false`). Lapisan itu ikut tema HP, bukan tema aplikasi, jadi tombolnya hampir hilang waktu aplikasi terang dibuka di HP yang gelap. Sejak Android 15 warna bar dari Flutter diabaikan, sehingga yang terlihat di sana adalah latar aplikasinya sendiri. Semua layar memakai `SafeArea`, jadi tidak ada isi yang tertutup tombol.
- **Kata bawaan Flutter dan bahasa untuk TalkBack diatur ke bahasa Indonesia,** memakai terjemahan yang sudah ada di `material_ui`, tanpa library baru. Bahasa HP tidak berpengaruh, karena semua teks aplikasinya memang bahasa Indonesia.

## M6

- **Tabel `error_reports` punya kolom tambahan `reason` dan `answer`** di luar rancangan awal di `CLAUDE.md`. `reason` menyimpan pilihan yang diketuk pelapor, `answer` menyimpan jawabannya sebagai teks biasa, supaya laporan "jawabanku harusnya benar" bisa langsung dicek.
- **Siapa saja boleh melapor, juga tanpa login, tapi ada batasnya di server:** 20 laporan per akun dan 200 untuk semua tamu digabung, dalam 24 jam terakhir. Risikonya, satu orang iseng bisa menghabiskan jatah tamu hari itu. Yang masuk dengan akun tidak terpengaruh. Laporan yang dikirim di detik yang sama persis bisa sedikit melewati batas, karena tabelnya tidak dikunci saat menghitung.
- **Waktu laporan dicatat server dan tidak bisa dikirim dari aplikasi.** Kalau bisa, waktu palsu dipakai untuk melewati batas harian.
- **Yang ikut dikirim adalah jawaban yang terakhir dicek.** Kalau belum pernah dicek, yang dikirim adalah jawaban yang sedang ada di layar. Panelnya memberi tahu kalau jawaban ikut dikirim.
- **Laporan tidak diantre saat internet putus.** Isinya tetap di panel dan bisa dikirim ulang, tapi hilang kalau panelnya ditutup. Kalau balasan server telat lebih dari 15 detik lalu dikirim ulang, laporannya bisa masuk dua kali.
- **Tombol Lapor tidak muncul di build tanpa kunci Supabase,** karena laporannya tidak punya tujuan.
- **Baris simbol diurutkan menurut bahasa soalnya.** Layar 360 cuma memuat sekitar tujuh tombol sebelum digeser, jadi yang paling sering dipakai ditaruh duluan. Semua simbol tetap ada.

## Ide pemilik (2026-12-25)

- **Arti ikon di bar Beranda:** api menyala kalau streaknya hidup, es kalau streaknya diselamatkan pelindung, api abu-abu kalau streaknya putus. Tidak ada kalimat menegur, supaya aturan main nomor 8 tetap terjaga. Barnya mengukur kemajuan roadmap.
- **Merah cuma untuk "Keluar".** "Ganti email" memakai warna bata yang sudah ada, supaya merah tetap berarti hati-hati.
- **"Nama" cuma ganti tulisan jadi "Nama pengguna".** Belum harus unik.
- **Masuk bisa dengan kode atau password.** Ini mengubah keputusan M4 yang cuma memakai kode.
- **Level punya nama tingkatan, dan stiker punya kelangkaan:** common, uncommon, rare, epic, mythic. Daftar stikernya menampilkan yang sudah dan belum terbuka. Foto profil dipilih dari stiker.
- **Pelajaran tampil sebagai kartu** di Kelas dan Jalur, dan ikon menggantikan ubin serta stiker di sana.
- **Leaderboard dan diskusi global ditunda** sampai setelah MVP. Alasannya ada di `PROGRESS.md`.
- **Tiap bagian boleh digabung ke `main` tanpa bertanya lagi,** asal semua tes lolos.
- **Akun baru selalu mulai dari kode email, password dipasang belakangan di Akun.** Jadi emailnya pasti milik orang itu, dan tidak perlu layar daftar atau layar lupa password: yang lupa tinggal masuk pakai kode lalu mengganti passwordnya.
- **Password minimal 8 karakter dan paling panjang 72 byte** (batas Supabase). Mengganti password tidak meminta password lama, jadi orang yang memegang HP yang sudah masuk bisa menggantinya. Ganti email tetap butuh dua kode.
- **Nama ikon ditulis di file pelajaran dan kelas** (`icon`), dan wajib ada di daftar yang dikenal aplikasi. Pelajaran tanpa ikon atau dengan nama yang salah bikin tes gagal, jadi tidak ada kartu kosong. Ikonnya dari Material Icons yang sudah terpasang.
- **Kartu pelajaran berada di bawah kotak kelasnya, bukan di dalamnya,** supaya tidak ada kotak di dalam kotak.
- **Bar roadmap menghitung pelajaran yang sudah ada isinya.** Selama CSS dan JavaScript masih kosong, barnya bisa penuh setelah HTML selesai, lalu turun lagi waktu pelajaran baru ditambahkan.
- **Ikon es tampil sampai target hari ini tercapai,** lalu kembali jadi api. Streak yang putus dan yang belum pernah dimulai sama-sama tertulis "Belum ada streak".
- **Kalender menandai hari yang ada pelajaran selesai, walau targetnya belum tercapai.** Hari yang ditutup pelindung tidak ditandai di sana; itu sudah terlihat di "Minggu ini" di Beranda.

## M7

- **Mini proyek adalah pelajaran terakhir di kelasnya,** dengan id `<kelas>/project`, 50 XP, dan batas 20 menit. Jadi ia memakai pemutar, sinkron, dan streak yang sudah ada, dan kotak hadiah baru terbuka setelah proyeknya selesai. Alamat `/project/<kelas>` diarahkan ke sana. Kotak yang sudah pernah dibuka tidak ditarik lagi.
- **Kode mini proyek disimpan di HP itu saja** dan dihapus saat keluar akun. Soal biasa tidak menyimpan ketikan, karena selesainya sebentar.
- **Check baru `textNotEmpty`** untuk "ada tulisannya", karena `:not(:empty)` menganggap spasi sebagai isi. `elementCount` juga menerima `min`, supaya orang boleh menulis lebih banyak dari yang diminta.
- **Tiga gambar buatan sendiri ditanam di sandbox** (`kucing.svg`, `kopi.svg`, `profil.svg`). Sandbox tidak punya akses internet, jadi tanpa itu pelajaran gambar cuma menampilkan gambar rusak.
- **Id tiga pelajaran HTML pertama tidak diubah** walau isinya ditulis ulang, supaya progres lama tetap terhitung.
- **Naik level butuh 20 XP, lalu 30, 40, dan seterusnya.** Level 9 mulai di 440 XP, kira-kira jumlah XP dari tiga kelas dasar, jadi tingkatan tertinggi bisa dicapai tanpa XP dobel. Level dihitung dari total XP, tidak disimpan.
- **Stiker terbuka dari belajar saja:** pelajaran pertama, kotak kelas, streak, atau tingkatan. Tidak ada yang acak dan tidak ada yang dijual.
- **Nama kelangkaan tetap Common sampai Mythic** sesuai permintaan pemilik, karena istilahnya sudah umum di game.
- **Foto profil ikut ke akun** (keputusan pemilik, 2026-12-25), lewat kolom `photo` di `profiles`. Yang disimpan cuma nama stikernya. Kalau dua HP berbeda, pilihan yang belum terkirim di HP itu yang menang, sama seperti nama.
- **JavaScript punya 11 pelajaran, bukan 10.** Membaca isian dan menambah elemen dipisah supaya tetap satu konsep per pelajaran. Totalnya 32 pelajaran, masih di kisaran "sekitar 30".
- **Check bisa mengetik dan mengetuk dulu sebelum melihat hasilnya** (`act`), karena tombol dan daftar tugas tidak bisa dinilai kalau tidak dicoba. Ini jalan di halaman yang dilihat pengguna, jadi isinya ikut berubah setelah Cek jawaban.
- **Check baru `computedStyleNot`** untuk soal yang warnanya bebas: yang dicek cuma bahwa nilainya sudah bukan bawaan.
- **Mini proyek CSS menentukan tiga nama class** (`kartu`, `daftar`, `tombol`). Tanpa itu hasilnya tidak bisa dicek, dan sisanya tetap bebas.
- **Check baru `outputWith`** menjalankan ulang kode pengguna dengan isi variabel yang lain, misalnya suhu 20. Tanpa itu, `console.log("Panas");` saja sudah lolos di pelajaran `if`. Batasnya: variabelnya harus tetap ada dengan nama dari soal.
- **Check baru `headHasNoContent`** membaca kode aslinya, karena browser diam-diam memindahkan isi `<head>` yang salah tempat ke `<body>`.
- **Mini proyek JavaScript meminta tugas baru masuk di ujung bawah.** Tanpa urutan yang jelas, aplikasi tidak bisa memastikan yang hilang memang tugas yang diketuk.
- **Keluar ditanya cuma kalau ada yang belum selesai.** Pelajaran selalu bertanya, karena langkahnya tidak disimpan. Aplikasi bertanya selama target hari ini belum tercapai; setelah itu keluar tanpa ditanya. Pesannya menyebut akibatnya apa adanya, tanpa membujuk. Tombol home dan daftar aplikasi terakhir tidak bisa ditanya; Android tidak mengizinkannya.
- **Panel Lapor tidak bisa ditutup dengan menyeretnya ke bawah,** karena seretan itu melewati pertanyaan soal catatan yang belum terkirim.
- **Kotak hasil cuma mengambil geseran jari kalau isinya bisa digulir.** Selain itu geserannya milik halaman pelajaran.
- **Judul pelajaran di Beranda 16 px dan isinya 12 px,** lebih kecil dari skala biasa, atas permintaan pemilik supaya bar roadmap yang menonjol. Tombolnya setinggi 36 px tapi area ketuknya tetap 48.
- **Tiap kelas punya halaman sendiri** (`/class/<id>`), karena kartu dua kolom tidak bisa dibuka di tempat. Dengan huruf besar kartunya jadi satu kolom.
- **"Terakhir dipelajari" mengingat dari mana pelajaran dibuka,** paling banyak empat tempat. Ini dan roadmap yang dipilih disimpan di HP itu saja; setelah ganti HP, roadmapnya dipilih sekali lagi.
- **Roadmap dibagi jadi bagian** (`sections` di `content/path.json`), dan nomornya dibuat aplikasi.
- **"Kelas baru" diisi tangan** lewat `new` di `content/path.json`. Kelas hilang dari situ setelah dipelajari.
- **Kelas "Segera hadir" di roadmap ditulis sekali** di `soon` paling luar `content/path.json`, lalu disebut judulnya di tiap bagian. Bagian yang belum punya kelas sama sekali boleh ada dan tampil "Segera hadir", seperti "Dasar back end".

## Kartu dan gerak (2026-12-25)

- **Semua gerakan memakai bawaan Flutter, tanpa library baru.** Paket `animations` tidak dipilih karena tarikan ke bawah tetap harus ditulis sendiri.
- **Kelas "Segera hadir" sekarang bisa dibuka,** isinya deskripsi saja, supaya orang tahu apa yang akan dipelajari.
- **Di layar tetap tertulis "Pelajaran", bukan "Modul",** karena Beranda, target harian, dan streak sudah memakai kata itu.
- **Panel Lapor tetap naik dari bawah, tidak membesar dari tombolnya,** karena panelnya menempel di sana dan harus bergeser waktu keyboard terbuka.
- **Skeleton cuma dipakai saat membuka aplikasi dan menunggu hasil kode.** Halaman lain datanya sudah ada di HP, jadi skeleton di sana cuma memperlambat.
- **Badge cuma muncul kalau ada yang bisa dilakukan atau dilihat:** kotak siap dibuka, XP dobel siap, atau kelas baru.
- **Ubin tidak lagi dipakai untuk kemajuan kelas.** Gantinya bar, garis di Jalur, dan angka. Ubin tetap ada di "Minggu ini" dan stiker.
- **Titik di tab Kelas hilang setelah tab itu dibuka,** walau kelas barunya belum dipelajari. Kalau tidak, titiknya bisa nyala berminggu-minggu untuk orang yang masih di HTML. Label "Baru" di kartunya tetap ada sampai kelasnya dipelajari.
- **Tombol kecil mengecil sampai 0,88, bukan 0,96,** karena di ikon dan teks pendek 0,96 cuma sekitar satu piksel.
- **Keluar akun selalu ditanya dulu.** Pesannya menyebut yang ikut terhapus dari HP: kode mini proyek dan pengaturan.

## Kunci dan ujian lompat kelas (2026-12-25)

- **Kelas di Jalur menunggu semua kelas sebelum dia,** bukan cuma yang persis sebelumnya. Kelas yang pelajaran pertamanya sudah selesai lewat tab Kelas tetap bisa dilanjutkan dari Jalur.
- **Ujian memakai soal dari pelajaran.** Satu soal yang merujuk "contoh tadi" ditulis ulang, jadi tidak perlu penanda khusus di konten.
- **Soal ujian diurutkan sesuai urutan pelajarannya,** supaya mulai dari yang mudah.
- **Kode yang kelamaan jalan dihitung salah, sandbox yang gagal dimuat tidak.** Yang kedua bisa dijawab ulang.
- **Aturan ujian dijelaskan di dialog sebelum mulai,** karena tiap soal cuma bisa dijawab sekali.
- **Kalau semua kelas lain sudah selesai, Beranda menawarkan pelajaran dari kelas yang dilompati.** Itu masih ada XP-nya.
- **Kelulusan tidak bisa dibatalkan dari aplikasi.** Semua pelajarannya tetap terbuka, jadi tidak ada yang hilang.
- **Kelulusan ujian yang belum terkirim menahan keluar akun,** sama seperti pelajaran, karena mengulang 10 soal itu repot.
- **Tombol di ujian tidak merespons selama 0,4 detik setelah ganti soal,** supaya ketukan dobel tidak ikut menjawab soal berikutnya.

## Password, kelancaran, dan menu bawah (2026-12-26)

- **Password diketik dua kali, lalu dikonfirmasi kode dari email** (keputusan pemilik). Kodenya sama dengan kode masuk (`signInWithOtp`), bukan `reauthenticate()` bawaan Supabase, karena di sana kode yang salah tetap diterima kalau sesinya masih baru. Pengecekan ini ada di aplikasi, jadi belum menahan orang yang memegang sesi dan memanggil server langsung.
- **Kode yang sudah benar tidak diminta lagi** kalau server lalu menolak passwordnya karena gampang ditebak.
- **Tanda "sudah punya password" disimpan di metadata akun** (`has_password`), karena Supabase tidak memberi tahu lewat API. Password yang dipasang sebelum hari ini baru dikenali setelah sekali masuk dengan password.
- **Semua tab disiapkan di awal.** Di Infinix, tab yang baru pertama dibuka butuh 21 sampai 38 ms untuk digambar, padahal jatahnya 16,7 ms. Sekarang tidak ada frame yang telat. Skeleton tidak dipakai di sini karena datanya memang sudah dimuat semua.
- **Ganti tema memakai gambar layar lama yang memudar,** bukan campuran warna. Frame yang telat turun dari 8 atau 9 jadi 1 per pergantian.
- **Kapsul menu bawah cuma di belakang ikon, namanya di bawah kapsul,** mengikuti contoh dari pemilik. Ikon tab yang dibuka jadi ikon isi. Warnanya tetap warna Kodelima.
- **Tidak ada lagi bayangan kotak waktu sesuatu dipencet** (permintaan pemilik). Yang tersisa cuma efek mengecil. Baris di Hadiah yang bisa diketuk sekarang ikut mengecil. Warna fokus untuk keyboard tetap ada.
- **Tab Hadiah jadi Koleksi,** isinya Hadiah dan Toko (disetujui pemilik, 2026-12-26). Alamat halamannya tetap `/rewards`, dan Toko dibuka lewat `?part=shop`, jadi tautan dari Beranda selalu mendarat di Hadiah.
- **Keping dihitung server.** Aplikasi cuma menyalin catatannya. Catatan di server tidak pernah berubah atau hilang, jadi salinannya digabung, bukan diganti. Jawaban lama yang datang belakangan tidak menghapus barang yang baru dibeli.
- **Harga dan daftar pelajaran berbayar ada di dua tempat** (aplikasi dan migrasi), dan tes memastikan isinya sama. Kelas baru butuh baris di `coin_lessons` sebelum dirilis. Kalau lupa, tesnya gagal.
- **Bingkai yang dipasang cuma tampil kalau barangnya memang dibeli.** Server tidak mengeceknya, karena bingkai cuma terlihat oleh pemilik akunnya sendiri. Kalau nanti ada papan peringkat atau forum, server harus ikut mengecek.
- **Tema dari toko disimpan di HP saja,** sama seperti tema dari kotak kelas.
- **Hadiah dan Toko bergeser seperti tab bawah, tapi cuma lewat ketukan** (gerakannya permintaan pemilik). Usapan tetap pindah ke tab aplikasi di sebelahnya, supaya satu gerakan tidak punya dua arti.
- **Angka dan bar kemajuan naik dalam 1 detik,** bukan 0,3 (permintaan pemilik). Bar ikut diperlambat karena bergerak bareng angkanya. Hitungannya diulang dari nol tiap kali layarnya muncul lagi, dan saldo keping juga diulang waktu pindah antara Hadiah dan Toko.

## Daftar menyatu dan sakelar kapsul (2026-12-26)

- **Gaya daftar dan sakelar mengikuti contoh gambar dari pemilik.** Warnanya tetap warna Kodelima. Daftar dipakai di Pengaturan, Hadiah, Stiker, dan daftar pelajaran supaya bentuknya sama di mana-mana.
- **Target harian ikut memakai sakelar kapsul,** karena bentuk lamanya sama dengan sakelar Hadiah dan Toko yang diganti.
- **Baris yang punya sakelar nyala/mati tidak mengecil waktu ditekan** (permintaan pemilik).
- **Foto profil pindah ke kanan bawah menggantikan ikon gerigi** dan membuka halaman utama Pengaturan (permintaan pemilik). Pojok kanan atas Beranda disiapkan untuk ikon forum, yang baru dipasang kalau halamannya sudah ada.

## Profil (2026-12-26)

- **Tab terakhir jadi Profil, dan Pengaturan dibuka lewat ikon gerigi di sana** (permintaan pemilik). Foto dan nama pindah dari Akun ke "Ubah profil", supaya mengubahnya cuma di satu tempat.
- **Email cuma tampil di halaman Akun** (permintaan pemilik). Ringkasan di Pengaturan menulis "Sudah masuk".
- **Role adalah arah belajar, bukan pekerjaan atau sekolah,** karena nanti profil bisa dilihat orang lain.
- **Role, deskripsi, dan stiker pilihan disimpan dan dikirim sebagai satu paket.** Ketiganya diubah di layar yang sama. Kalau dua HP berbeda, perubahan yang belum terkirim di HP itu yang menang.
- **Server menolak role di luar daftar, deskripsi lebih dari 150 huruf, dan lebih dari 4 stiker.** Server belum mengecek apakah stikernya memang sudah terbuka. Aplikasi menyembunyikan yang belum. Ini perlu dicek server begitu profil bisa dilihat orang lain di forum.
- **Perubahan di "Ubah profil" baru tersimpan setelah "Simpan",** kecuali foto, yang dari dulu langsung berganti waktu stikernya diketuk.

## Stiker kelas (2026-12-26)

- **Enam stiker baru: satu per kelas yang tamat dan satu per mini proyek.** Dihitung dari catatan pelajaran yang sudah ada, jadi tidak butuh tabel baru. Yang sudah tamat sebelumnya langsung mendapatnya.
- **Lulus ujian lompat kelas tidak memberi stiker,** karena pelajarannya belum dikerjakan.
- **Stiker kelas tetap terbuka kalau kelasnya mendapat pelajaran baru,** asal kotak kelasnya sudah dibuka. Kotak itu cuma bisa dibuka setelah semua pelajaran selesai.

## Beranda sebagai dashboard (2026-12-26)

- **Semua isi Beranda muat di satu layar HP biasa tanpa digulir** (permintaan pemilik). Teks besar dan layar pendek tetap bisa digulir. Ini menggantikan susunan lama dengan bar roadmap di atas dan judul pelajaran yang lebih kecil.
- **Kabar terbaru cuma satu baris,** yang paling mendesak dulu: XP dobel yang bisa dinyalakan (ada batas waktunya), kotak yang siap dibuka, lalu kelas baru.
- **XP minggu ini dihitung dari pelajaran yang pertama kali selesai minggu ini.** Mengulang pelajaran menambah jumlah pelajarannya, tapi tidak XP-nya.
- **Level pindah ke Profil dan Koleksi, jumlah pelindung tampil di kotak Streak.** Kemajuan roadmap ada di Profil.
- **Ikon forum dan jalan cepat "Tanya" dipasang bersama forumnya,** supaya tidak ada tombol yang belum bisa dipakai.

## Forum (2026-12-26)

- **Aplikasi tidak menyentuh tabel forum langsung.** Semua lewat fungsi di server, jadi aturan, blokir, dan batas kirim tetap berlaku walau orang memakai aplikasi yang diubah.
- **Nama forum dipilih sekali dan tidak bisa diganti,** supaya orang tidak bisa ganti nama setelah berbuat buruk. Nama di Pengaturan tidak pernah tampil di forum.
- **Kabar langsung (Supabase Realtime) cuma berupa tanda "ada yang berubah".** Isinya diambil lagi lewat fungsi server, jadi pesan dari orang yang diblokir tidak ikut terkirim.
- **Pilihan hapus, lapor, dan blokir muncul waktu pesannya diketuk.** Tombol di tiap pesan bikin obrolan penuh.
- **Project yang dibagikan diambil dari kode mini proyek di HP itu.** Kode itu belum ikut akun, jadi di HP lain harus dikerjakan dulu.
- **Isi laporan disimpan sebagai salinan,** jadi tetap bisa dibaca setelah pesannya dihapus.
- **Profil orang lain cuma berisi yang dikirim server:** nama forum, foto, arah belajar, deskripsi, stiker, streak terpanjang, XP, dan pelajaran yang selesai. Email, nama di Pengaturan, dan tanggal belajar tidak pernah dikirim.
- **Stiker di profil orang lain dihitung ulang di HP yang melihat,** memakai aturan yang sama dengan stiker sendiri. Server cuma menyaring stiker dan bingkai toko yang belum dibeli.
- **Streak terpanjang dihitung server** karena tanggal belajarnya rahasia. Aturannya harus sama dengan `lib/logic/streak.dart`; kalau salah satu diubah, yang lain ikut.
- **Library baru `image_picker` (disetujui pemilik),** untuk memilih foto dari galeri. Buatan tim Flutter, dan memakai pemilih foto bawaan Android, jadi aplikasi tidak perlu izin membaca seluruh galeri.
- **Foto dibuat ulang dari titik warnanya di HP, bukan cuma dikecilkan.** `image_picker` menyalin lagi data lokasi ke foto yang dikecilkan. Dengan dibuat ulang (sisi terpanjang 1280, paling besar 200 KB), lokasi, waktu, dan merek HP tidak ikut. Pembuat JPEG-nya ada di `MainActivity.kt`; iOS nanti butuh versinya sendiri.
- **Foto disimpan di tempat tertutup (bucket `forum-photos`).** Yang bisa membukanya cuma anggota yang bisa melihat pertanyaannya. Server menolak file di atas 250 KB, selain JPEG, dan lebih dari 10 foto sehari.
- **Kalau internet putus di tengah pengiriman, fotonya dibiarkan di server,** karena pertanyaannya mungkin sudah masuk. Akibatnya bisa ada foto tanpa pertanyaan, yang cuma bisa dibuka pengirimnya.

## Visibilitas (2026-12-27)

- **Akun privat berarti orang lain cuma melihat nama forum dan foto.** Arah belajar, deskripsi, stiker, streak, XP, dan pelajarannya tidak dikirim server, jadi aplikasi yang diubah pun tidak bisa melihatnya. Tulisan di forum tetap terlihat, karena memang ditulis untuk dibaca orang.
- **Akun baru mulai sebagai akun publik,** sama seperti sebelum pilihan ini ada.
- **Daftar yang diblokir cuma ada di Visibilitas,** tidak lagi di Aturan forum (permintaan pemilik).

## Badge, foto profil, dan hasil kelas (2026-12-27)

- **Badge cuma didapat dari kelas:** satu waktu kelasnya tamat dan satu dari mini proyeknya. Streak, level, dan pelajaran pertama tidak memberi badge (keputusan pemilik).
- **Halaman hasil kelas menjumlahkan seluruh kelas, bukan pelajaran terakhir saja.** Yang didapat dari pelajaran terakhir sudah tampil di ringkasan pelajaran sebelumnya.
- **Halaman itu cuma muncul sekali, setelah pelajaran yang menamatkan kelas.** Mengulang pelajaran tidak memunculkannya lagi. Kalau kelas mendapat pelajaran baru nanti, menamatkannya lagi memunculkannya sekali lagi.
- **Popup cuma muncul setelah pelajaran selesai atau setelah membeli.** Level, streak, dan badge dari satu pelajaran digabung jadi satu popup, dan tulisannya tidak diulang di ringkasan pelajaran.
