# PROGRESS

## Selesai (M0)

- Expo SDK 58, Expo Router, TypeScript strict
- ESLint, Prettier, Jest (jest-expo dan React Native Testing Library)
- Rute placeholder untuk semua layar di bagian 11 CLAUDE.md
- Folder struktur sesuai CLAUDE.md bagian 12, tema dasar di `src/theme`
- README, DECISIONS, DESIGN (draft), `scripts/termux-env.sh`

## Belum selesai

- Cek di HP lewat Expo Go (dilakukan pemilik)
- Arah desain di `DESIGN.md`

## Langkah berikutnya

M1: skema konten zod, loader, 3 pelajaran contoh, pemutar pelajaran (`explain` dan `multiple_choice`). Branch baru `m1-lesson-player`.

## Cara coba di HP

1. Di Termux: `cd ~/projects/Codagame && source scripts/termux-env.sh`
2. `npx expo start`
3. Buka Expo Go dan scan QR. Kalau gagal: `npx expo start --tunnel`

## Butuh dari pemilik

- Repo GitHub tujuan push (belum ada remote)
- Arah desain untuk `DESIGN.md`: warna, font, suasana
- Coba di HP dengan Expo Go dan kabari hasilnya
- Putuskan: hapus salinan lama `/storage/emulated/0/projects/Codagame/CLAUDE.md` atau tidak
