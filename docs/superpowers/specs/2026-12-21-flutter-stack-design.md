# Ganti stack ke Flutter (restart dari nol)

Tanggal: 2026-12-21. Disetujui pemilik di percakapan.

## Kenapa

Pemilik mengulang proyek dari nol (hanya `CLAUDE.md` dan skill yang disimpan) dan memilih Flutter karena ingin build aplikasi yang stabil. Urusan kode diserahkan penuh ke Claude; pemilik tetap belajar HTML, CSS, dan JavaScript lewat aplikasinya. Pemilik membangun dari laptop Linux, bukan dari HP.

## Tujuan

- Stack di `CLAUDE.md` diganti ke Flutter. Aturan main, fitur, konten, data Supabase, layar, dan urutan milestone tidak berubah.
- M0 dikerjakan ulang dengan Flutter.

## Bukan tujuan

- Gaya UI. Gaya lama (kaca dan aurora) dibuang; gaya baru dibahas terpisah sebelum sistem desain dibuat.
- iOS (tetap di luar MVP). Folder `ios/` tidak dibuat dulu.
- APK otomatis dari GitHub Actions. Pemilik fokus di laptop, jadi uji HP lewat `flutter run`.

## Pendekatan yang dipertimbangkan

1. **Tetap Expo.** Paling cocok untuk sandbox web (iframe asli) dan uji instan lewat Expo Go. Ditolak pemilik.
2. **Flutter untuk Android dan web (dipilih).** Satu SDK, ketergantungan paket lebih sedikit. Biaya: sandbox web lewat `HtmlElementView`, unduhan awal web lebih berat, tidak ada Expo Go.
3. **Flutter untuk Android, web terpisah (HTML biasa).** Sandbox web paling alami, tapi dua kode untuk satu aplikasi, bertentangan dengan "satu kode" dan "pelajaran sama lengkap di HP dan komputer".

## Peta stack

| Dulu (Expo) | Sekarang (Flutter) |
|---|---|
| Expo Router | go_router |
| TypeScript strict + zod | Dart (`flutter_lints` + mode ketat) + model `fromJson` yang menolak data salah |
| Jest + RNTL | `flutter_test` |
| ESLint + Prettier | `flutter analyze` + `dart format` |
| iframe / react-native-webview | iframe lewat `HtmlElementView` (web) / `webview_flutter` (Android) |
| `harness.ts` | `assets/sandbox/harness.js` (JS biasa, berjalan di dalam sandbox) |
| supabase-js | supabase_flutter |
| expo-notifications | flutter_local_notifications |
| EAS Build | `flutter build apk` di laptop |
| Vercel (`expo export`) | Vercel (`flutter build web`) |

## Batasan

- Laptop CachyOS (Arch). Java dipasang pemilik lewat `pacman` (butuh `sudo`). Flutter SDK dan Android command-line tools dipasang di home tanpa `sudo`.
- Tanpa Mac, tanpa layanan berbayar.
- Web Flutter mengunduh mesin render (beberapa MB) saat pertama dibuka. Diterima; Android tidak terdampak.

## Diserahkan ke pembangun

- Versi Flutter: channel stable terbaru saat dipasang.
- State management: mulai tanpa paket (`setState`/`ValueNotifier`); tambah paket hanya kalau dibutuhkan dan dicatat di `DECISIONS.md`.
- Cara mengetes `harness.js` (dibahas di M3): kandidat `flutter test --platform chrome` supaya cek DOM berjalan di browser asli.
