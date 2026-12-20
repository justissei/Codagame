# Codagame

Aplikasi belajar web dari nol (HTML, CSS, JavaScript) dalam bahasa Indonesia. Satu kode jalan di web, Android, dan iOS. Dibuat dengan Expo (kerangka React Native) dan Expo Router (rute berbasis nama file).

Status sekarang: milestone M0 (kerangka proyek). Pelajaran belum ada.

## Yang dibutuhkan

- Node.js 22 (minimal 22.13), 24 (minimal 24.3), atau 26 ke atas. Versi 23 dan 25 tidak didukung. Sudah termasuk `npm`.
- Git
- Di HP: aplikasi Expo Go dari Play Store

## Jalankan dari Linux

URL repo baru ada setelah pemilik membuat repo GitHub dan push ke sana (lihat `PROGRESS.md`, bagian "Butuh dari pemilik").

```sh
git clone <url-repo> Codagame
cd Codagame
npm install
npx expo start
```

Buka Expo Go di HP, lalu scan QR yang muncul di terminal. HP dan komputer harus satu Wi-Fi. Kalau QR tidak nyambung, pakai tunnel (jalur lewat internet):

```sh
npx expo start --tunnel
```

## Jalankan dari Termux (HP Android)

1. Simpan repo di `~` (misalnya `~/projects/Codagame`), jangan di `/storage/emulated/0`. Penyimpanan bersama Android tidak mendukung symlink (pintasan file), jadi `npm install` rusak di sana.
2. Pasang alat: `pkg install nodejs git clang`
3. Sebelum menjalankan perintah npm, muat pengaturan Termux di shell yang sama:

   ```sh
   source scripts/termux-env.sh
   ```

   Skrip ini membuat satu file kecil (`~/.local/lib/libemutls.so`) sekali saja. Tanpa itu, `npm test` bakal gagal dengan error soal preset atau modul native.

4. Lanjut seperti di Linux: `npm install`, lalu `npx expo start`.

## Jalankan di browser

```sh
npm run web
```

## Perintah lain

| Perintah               | Fungsi                           |
| ---------------------- | -------------------------------- |
| `npm test`             | Jalankan tes (Jest)              |
| `npm run lint`         | Cek gaya kode (ESLint)           |
| `npm run typecheck`    | Cek tipe TypeScript              |
| `npm run format`       | Rapikan kode (Prettier)          |
| `npm run format:check` | Cek kerapian tanpa mengubah file |

## Environment variable

Salin `.env.example` ke `.env` dan isi nanti saat Supabase dipakai (M4). Jangan commit `.env`.

## Dokumen

- `CLAUDE.md`: brief proyek dan aturan kerja
- `PROGRESS.md`: sudah apa, lanjut apa
- `DECISIONS.md`: keputusan dan alasannya
- `DESIGN.md`: arah desain
