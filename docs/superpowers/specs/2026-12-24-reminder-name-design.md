# M5 bagian 3: pengingat harian dan nama

Disetujui pemilik 2026-12-24. Rincian di bawah yang belum dibahas dengan pemilik ditandai "pilihan Claude".

## Kenapa

Pengingat membantu orang yang memang mau belajar tapi lupa. Tidak boleh membuat orang merasa bersalah (aturan main 8), jadi mati secara bawaan dan kalimatnya netral.

## Pilihan

- **Dipilih:** notifikasi dijadwalkan di HP lewat `flutter_local_notifications`, satu per hari untuk 14 hari ke depan, dihitung ulang tiap aplikasi dibuka atau progres berubah. Hari yang targetnya sudah tercapai bisa dilewati.
- **Satu notifikasi berulang tiap hari:** lebih sederhana, tapi tetap muncul walau target hari itu sudah tercapai.
- **Notifikasi dari server:** butuh layanan tambahan dan internet.

## Pengingat

- Sakelar di Pengaturan, mati secara bawaan. Izin notifikasi baru diminta saat sakelarnya dinyalakan, lalu pengguna memilih jam. Jam yang ditawarkan 19.00 (pilihan Claude). Kalau pemilihan jam dibatalkan, pengingat tetap mati.
- Kalau izinnya ditolak, sakelar tetap mati dan ada pesan cara mengizinkannya.
- Judul "Kodelima", isi "Waktunya belajar sebentar?". Tidak menyebut streak atau hari yang bolong.
- Kalau target hari itu sudah tercapai, pengingat hari itu dibatalkan.
- Kalau aplikasi tidak dibuka 14 hari, pengingat berhenti sendiri (pilihan Claude).
- Waktunya bisa telat sampai sekitar satu jam. Izin alarm tepat waktu tidak diminta (pilihan Claude).
- Pengaturan ini milik HP, tidak ikut akun, dan terhapus saat keluar (pilihan Claude). Kolom `profiles.reminder_time` tidak dipakai.

## Nama

- Kolom "Nama panggilan" di Pengaturan, boleh kosong, paling panjang 50 huruf.
- Kalau diisi, judul Beranda jadi "Halo, Rani". Kalau kosong tetap "Kodelima".
- Ikut akun lewat `profiles.display_name`, dengan aturan yang sama seperti target harian: yang baru diganti di HP menang, dan tidak menahan tombol "Keluar".

## Cek selesai

Tidak ada permintaan izin sebelum sakelar dinyalakan; tes untuk jam yang sudah lewat, target tercapai, dan pergantian bulan; nama muncul di HP kedua; APK berhasil dibuat; notifikasi benar-benar muncul di HP.
