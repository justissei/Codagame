# Progres

## M0: Setup Flutter (branch `m0-setup`)

**Sudah:**
- Flutter stable (Dart 3.14) di `~/development/flutter`, Android command-line tools di `~/Android/Sdk`.
- Kerangka aplikasi: semua rute dari `CLAUDE.md` bagian 11 tampil sebagai layar berisi judul saja. Alamat yang tidak dikenal menampilkan "Halaman nggak ketemu".
- Tes rute (10 tes), analisis ketat, dan format: semua lolos.
- `flutter build web` berhasil, layar Beranda dan "Halaman nggak ketemu" sudah dicek di browser.
- Folder proyek (bagian 12), README, DECISIONS, `.env.example`.

**Belum:**
- Java 17 belum terpasang, jadi Android SDK belum lengkap dan aplikasi belum dicoba di HP.

**Langkah berikutnya:**
1. Pasang Java, lengkapi Android SDK, lalu coba di HP.
2. Pilih gaya UI baru (brainstorming), tulis `DESIGN.md`, lalu M0b: design system.

## Cara coba di HP

Lihat README bagian "Jalankan". Singkatnya: nyalakan USB debugging, colok HP, lalu `flutter run`. Yang harus terlihat: tulisan "Beranda" di tengah layar. Tombol back Android di Beranda harus menutup aplikasi.

## Butuh dari pemilik

- [ ] Jalankan `sudo pacman -S --needed jdk17-openjdk`.
- [ ] Coba aplikasinya di HP (setelah Java terpasang).
- [ ] Pilih arah gaya UI baru (dibahas di sesi brainstorming berikutnya).
- [ ] Pilih mode antislop: 1 (dicek SAAT membuat UI) atau 2 (dicek SETELAH selesai).
