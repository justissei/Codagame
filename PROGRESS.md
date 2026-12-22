# Progres

## M0: Setup Flutter (selesai, sudah di `main`)

Flutter, go_router, analisis ketat, tes rute, README cara jalan dari Linux. Jalan di Chrome, emulator, dan HP asli.

## M0b: Design system "Lantai tegel" (branch `m0b-design-system`)

**Sudah:**
- Tema terang dan gelap (ikut pengaturan HP), warna di `lib/theme/`, font Lexend dibundel.
- Lantai ubin progres bab (`TileFloor`), panel, dan menu bawah Beranda/Jalur/Pengaturan.
- Beranda sesuai sketsa, dengan data contoh.
- `DESIGN.md` berisi arah desain lengkap.
- 34 tes lolos (kontras warna, status ubin, rute, Beranda di HP sempit, layar lebar, dan mode gelap).
- Dicoba di HP Infinix lewat kabel dengan hot reload, terang dan gelap: Lanjutkan → pelajaran, Back → Beranda, Jalur, Pengaturan. Dicek juga di web pada lebar 390 dan 1280, tanpa error di console.

**Belum:** layar selain Beranda masih berisi judul saja (diisi di milestone masing-masing). Angka di Beranda masih contoh.

**Langkah berikutnya:** merge M0b ke `main` (kalau pemilik setuju), lalu M1: model konten, loader, 3 pelajaran contoh, pemutar pelajaran.

## Cara coba di HP

1. Colok HP, pastikan USB debugging nyala.
2. Di terminal folder proyek: `flutter run`. Pilih HP-nya kalau ditanya.
3. Saat aplikasi jalan, ubah kode lalu tekan `r` di terminal untuk hot reload (atau simpan file di VS Code kalau jalan lewat F5).

Yang harus terlihat: Beranda dengan tombol "Lanjutkan pelajaran" dan lantai ubin "3 dari 10 selesai". Ganti HP ke mode gelap, dan aplikasinya ikut gelap.

## Butuh dari pemilik

- [ ] Setuju merge `m0b-design-system` ke `main`?
