# Progres

## M0: Setup Flutter (branch `m0-setup`)

**Sudah:**
- Flutter stable (Dart 3.14) di `~/development/flutter`, Android command-line tools di `~/Android/Sdk`.
- Kerangka aplikasi: semua rute dari `CLAUDE.md` bagian 11 tampil sebagai layar berisi judul saja. Alamat yang tidak dikenal menampilkan "Halaman nggak ketemu".
- Tes rute (10 tes), analisis ketat, dan format: semua lolos.
- `flutter build web` berhasil, layar Beranda dan "Halaman nggak ketemu" sudah dicek di browser.
- Folder proyek (bagian 12), README, DECISIONS, `.env.example`.
- Java 17, Android SDK 36, dan emulator `codagame_pixel`. `flutter doctor` centang untuk Flutter, Android, dan Chrome.
- APK debug jalan di emulator: Beranda muncul, tombol back di Beranda menutup aplikasi.

**Belum:**
- Coba di HP asli (belum ada kabel data; bisa juga lewat wireless debugging, lihat README).

**Langkah berikutnya:** pilih gaya UI baru (brainstorming), tulis `DESIGN.md`, lalu M0b: design system.

## Cara coba di HP

Lihat README bagian "Jalankan". Tanpa HP: pilih emulator `codagame_pixel` di VS Code lalu F5. Yang harus terlihat: tulisan "Beranda" di tengah layar. Tombol back Android di Beranda harus menutup aplikasi.

## Butuh dari pemilik

- [ ] Coba aplikasinya di HP asli kalau sempat (kabel atau wireless debugging).
- [ ] Pilih arah gaya UI baru (dibahas di sesi brainstorming berikutnya).
- [ ] Pilih mode antislop: 1 (dicek SAAT membuat UI) atau 2 (dicek SETELAH selesai).
