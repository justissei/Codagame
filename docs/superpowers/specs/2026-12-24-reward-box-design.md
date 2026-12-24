# M5 bagian 2: kotak hadiah bab

Disetujui pemilik 2026-12-24. Rincian di bawah yang belum dibahas dengan pemilik ditandai "pilihan Claude".

## Kenapa

Menyelesaikan satu bab itu pencapaian besar buat pemula. Hadiahnya kecil, bisa dipakai, dan isinya sudah pasti. Tidak ada hadiah acak dan tidak ada yang dijual (aturan main 8).

## Pilihan

- **Dipilih:** satu tema editor dan satu stiker ubin yang tetap untuk tiap bab. Pengguna tahu apa yang didapat.
- **Isi acak:** lebih mengejutkan, tapi mendorong orang mengejar undian. Ditolak.
- **Terbuka sendiri tanpa kotak:** lebih sederhana, tapi momennya hilang.

## Aturan

- Kotak bisa dibuka setelah semua pelajaran bab selesai. Mini proyek ikut jadi syarat begitu layarnya ada (M7). Bab tanpa pelajaran tidak punya kotak.
- Kotak yang sudah dibuka tetap terbuka, walau nanti babnya ditambah pelajaran (pilihan Claude).
- Isi:

| Bab | Tema editor | Stiker |
|---|---|---|
| HTML dasar | Kebun malam (hijau tua) | Kurung siku |
| CSS dasar | Bata (cokelat bata) | Lapis warna |
| JavaScript dasar | Arang (hampir hitam, huruf oker) | Saklar |

- Tema hanya mengubah editor kode, sama di mode terang dan gelap (pilihan Claude).

## Data

Tabel `rewards (user_id, reward_id, earned_at)`. `reward_id` adalah id bab. RLS per pengguna; hanya bisa dibaca dan ditambah. Hadiah tamu ikut ke akun saat masuk. Tema yang sedang dipakai disimpan di HP saja (pilihan Claude). Hadiah yang belum terkirim tidak menahan tombol "Keluar", karena kotaknya bisa dibuka lagi.

## Layar

- **`/reward/<bab>`:** terkunci (syarat dan jumlah pelajaran selesai), siap ("Buka kotak"), terbuka (stiker, contoh tema, "Pakai tema ini").
- **Animasi:** empat sisi kotak terlipat keluar, 500 ms. Langsung terbuka kalau animasi HP dimatikan.
- **Jalur:** baris "Kotak hadiah" di tiap bab, dan stiker di samping judul bab setelah kotak dibuka.
- **Selesai pelajaran:** kalau bab tuntas dan kotaknya belum dibuka, tombol utamanya "Buka kotak hadiah".
- **Pengaturan:** kotak "Tema editor" untuk memilih "Bawaan" atau tema yang sudah didapat.

## Cek selesai

Kotak tidak bisa dibuka sebelum bab selesai; pengguna A tidak bisa membaca atau menambah hadiah B; hadiah muncul di HP kedua; semua tema lolos kontras AA; dicek di HP.
