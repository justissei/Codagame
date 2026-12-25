# M6: lapor salah dan baris simbol

Disetujui pemilik 2026-12-25 (cara A). Rincian yang belum dibahas dengan pemilik ditandai "pilihan Claude".

## Kenapa

Soal bisa salah, dan pemula yang jawabannya benar tapi ditolak gampang menyerah. Tombol lapor ada di tiap soal (aturan main 6). Baris simbol diurutkan ulang karena layar HP 360 cuma memuat 7 simbol.

## Pilihan

- **A, dipilih:** laporan langsung dikirim. Kalau gagal, isinya tetap di layar dan bisa dicoba lagi.
- **B:** laporan diantre di HP lalu terkirim sendiri. Tidak dipilih.

## Layar

- "Lapor" di kanan atas tiap soal, tidak di langkah penjelasan. Tanpa kunci Supabase di `.env` tombolnya tidak ada.
- Tombol itu membuka panel dari bawah: "Ada yang salah di soal ini?", empat pilihan, kolom "Catatan (di bawahnya: Boleh kosong)", kalimat "Jawaban terakhirmu ikut dikirim.", lalu "Kirim laporan".
- Pilihan: Jawabanku harusnya benar, Soalnya membingungkan, Ada salah ketik, Lainnya. Salah satunya wajib. Kalau belum ada yang dipilih, tombolnya tetap bisa diketuk dan panelnya memberi tahu.
- Kalimat soal jawaban hanya muncul kalau memang ada jawaban yang dikirim.
- Setelah terkirim, isi panel diganti ucapan terima kasih dan tombol "Balik ke soal".
- Gagal: "Belum terkirim. Cek internetmu, lalu coba lagi." Batas harian: "Laporan hari ini sudah penuh. Coba lagi besok, ya." Sebab lain: "Belum terkirim. Coba lagi sebentar lagi."

## Jawaban yang dikirim (pilihan Claude)

Jawaban yang terakhir dicek, atau yang sedang ada di layar kalau belum pernah dicek. Bentuknya teks yang bisa dibaca dari dashboard: tulisan pilihannya, baris kode sesuai urutan, atau kodenya. Bukan id.

## Data

Tabel `error_reports` dari `CLAUDE.md` bagian 10, ditambah `answer` (disetujui) dan `reason` (pilihan Claude, isinya pilihan yang diketuk).

- Pengguna yang masuk mengirim atas namanya sendiri. Tamu mengirim dengan `user_id` kosong.
- Tidak ada yang bisa membaca, mengubah, atau menghapus lewat aplikasi.
- Waktu laporan diisi server, supaya batas hariannya tidak bisa diakali.
- Batas (pilihan Claude): 20 laporan per akun dan 200 untuk semua tamu, dihitung dalam 24 jam terakhir. Trigger menolak dengan kode `PT429`, yang oleh PostgREST dijadikan status 429.
- Panjang di tabel: cerita 1000 karakter, jawaban 4000. Kolom cerita di aplikasi berhenti di 500, dan jawaban yang lebih panjang dipotong.

## Baris simbol

| Bahasa | Urutan |
|---|---|
| HTML | `< > / = " ' : ; ( ) { }` |
| CSS | `{ } : ; ( ) " ' / > < =` |
| JavaScript | `( ) { } ; = " ' : < > /` |

## Cek selesai

Laporan tamu dan akun masuk ke `error_reports`; tidak ada yang bisa membacanya dari aplikasi; isi panel tetap ada setelah gagal; dicek di HP mode gelap dan terang.
