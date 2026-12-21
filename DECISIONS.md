# Keputusan

Keputusan yang tidak tertulis di `CLAUDE.md`, dengan alasannya. Terbaru di bawah.

## M0

- **Stack Flutter, bukan Expo.** Alasan dan pilihan lain ada di `docs/superpowers/specs/2026-12-21-flutter-stack-design.md`.
- **Org `com.codagame`.** Jadi ID aplikasi Android `com.codagame.codagame`. Bisa diganti sebelum rilis Play Store.
- **Platform cuma `android` dan `web`.** iOS di luar MVP (bagian 14) dan butuh Mac, jadi folder `ios/` belum dibuat.
- **Library `go_router`.** Navigasi berbasis URL, wajib menurut `CLAUDE.md` bagian 4.
- **Library `material_ui`, bukan `package:flutter/material.dart`.** Sejak Flutter 3.47, widget Material dipindah ke paket `material_ui` dan impor lama ditandai usang. Template `flutter create` sudah memakainya.
- **Satu `PlaceholderScreen` untuk semua rute.** Isinya cuma judul. Tiap milestone mengganti layarnya dengan yang asli. Gaya UI ditentukan di M0b.
- **URL pakai hash (`/#/path`).** Bawaan Flutter web. Refresh di alamat mana pun tetap jalan di hosting statis tanpa aturan rewrite. Bisa dipertimbangkan ulang di M8.
- **ID pelajaran bergaris miring ditunda ke M1.** ID seperti `html-basics/01-what-is-html` belum cocok dengan rute `/lesson/:id`. Sekarang alamat itu menampilkan "Halaman nggak ketemu" (dikunci di tes).
- **`CodagameApp` pakai `StatefulWidget`.** Router dibuat sekali, tidak dibuat ulang tiap rebuild.
- **Lokasi alat:** Java 17 lewat pacman, Flutter di `~/development/flutter`, Android SDK di `~/Android/Sdk` (tanpa Android Studio).
- **Emulator `codagame_pixel`** (Pixel 7, Android 36, x86_64 dengan KVM) untuk uji Android tanpa HP. Pemilik belum punya kabel data.
