# DECISIONS

Keputusan yang tidak tertulis di `CLAUDE.md`. Format: tanggal, keputusan, alasan.

- 2026-12-20: Repo di home Termux (`~/projects/Codagame`), bukan `/storage/emulated/0`. Penyimpanan bersama Android tidak punya symlink dan bit exec, jadi `node_modules/.bin` rusak. GitHub jadi jalur sinkron ke Linux dan sesi cloud. Salinan lama `CLAUDE.md` di penyimpanan bersama dibiarkan sampai pemilik bilang boleh dihapus.
- 2026-12-20: Folder `src/theme/` ditambah (warna, jarak, target sentuh 44 px). Satu tempat untuk token supaya layar konsisten.
- 2026-12-20: Prettier: `singleQuote`, `trailingComma: all`, `printWidth: 100`. Baris 100 muat di layar komputer dan masih terbaca di diff.
- 2026-12-20: `eslint-config-prettier` dipasang supaya ESLint tidak bentrok dengan Prettier.
- 2026-12-20: `@testing-library/react-native` dipasang untuk tes komponen (sesuai stack di CLAUDE.md). v14: `render` dan `renderRouter` bersifat async, jadi tes perlu `await`.
- 2026-12-20: `CLAUDE.md` masuk `.prettierignore` supaya format brief tidak berubah otomatis.
- 2026-12-20: `tsconfig.json` memakai `types: ["jest"]`. TypeScript 6 tidak lagi memuat paket `@types` otomatis. Tipe global baru (ambient types) ditambah ke daftar itu.
- 2026-12-20: Termux: shebang binary tidak jalan dan resolver native Jest butuh `__emutls_get_address`. Solusi: `scripts/termux-env.sh` (shim `libemutls.so` lewat `LD_PRELOAD`), di-`source` sebelum perintah npm.
- 2026-12-20: Skill ui-ux-pro-max (@8509e35) dan antislop (@37bbd15) disalin ke `.claude/skills/` supaya sesi cloud punya juga.
- 2026-12-20: Skill generate-icons (github.com/sergiobanhos/generate-icons @e407e6d) disalin ke `.claude/skills/generate-icons/` atas permintaan pemilik, untuk membuat ikon orisinal yang cocok dengan tema. Folder `docs/` (screenshot README) tidak ikut. Skripnya Python stdlib saja, tanpa akses jaringan.
- 2026-12-20: Skill impeccable (github.com/pbakaus/impeccable @ba1ff6f, v4.13.16) disalin ke `.claude/skills/impeccable/` atas permintaan pemilik, untuk desain, audit, dan polish UI. Hook otomatisnya (`.claude/settings.json` di repo asal) sengaja tidak dipasang. Launcher `scripts/impeccable` mengunduh binary engine dari GitHub Releases resmi saat pertama dipakai dan mengecek checksum; kalau gagal (misalnya di Termux), skill membaca PRODUCT.md dan DESIGN.md langsung.
- 2026-12-20: Id pelajaran memakai slash (`html-basics/01-what-is-html`) tapi rute `/lesson/[id]` satu segmen. Ditunda ke M1 (pilihan: encode id atau rute catch-all).
- 2026-12-20: `npm audit` melaporkan kerentanan tingkat moderate di dependensi turunan. Dibiarkan dulu; ditinjau lagi sebelum rilis (M8).
- 2026-12-20: `touchMin` = 44 px sesuai CLAUDE.md. Pedoman Android menyarankan 48dp; ditinjau lagi di M6.
