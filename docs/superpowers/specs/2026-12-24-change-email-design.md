# Ganti email akun

Disetujui pemilik 2026-12-24: dua kode, email lama lalu email baru. Nomor HP ditandai "Segera hadir". Rincian lain di bawah adalah pilihan Claude.

## Kenapa

Orang bisa ganti alamat email dan progresnya harus tetap ikut. Kode ke email lama mencegah orang yang memegang HP-mu mengambil akunmu. Kode ke email baru memastikan alamatnya tidak salah ketik.

## Pilihan

- **Dipilih:** dua kode, memakai alur "Secure email change" bawaan Supabase. Tidak perlu server tambahan.
- **Kode ke email lama saja:** salah ketik alamat baru bikin akun terkunci, karena aplikasi ini tidak punya password.
- **Kode ke email baru saja:** siapa pun yang memegang HP yang tidak terkunci bisa mengambil akunnya.

## Alur

1. Pengaturan > Akun > "Ganti email". Tombolnya ada kalau sudah masuk dan sesinya belum habis.
2. Isi email baru. Alamat yang sama dengan sekarang ditolak di HP. Alamat milik akun lain ditolak server, dengan pesannya sendiri.
3. Dua kode terkirim. Layar meminta kode dari email lama, lalu kode dari email baru.
4. Kembali ke Akun, email baru sudah tampil. Progres tidak berubah karena akunnya sama.

- Email akun tidak berubah sebelum kedua kode benar.
- "Kirim ulang" membuat dua kode baru dan kode lama tidak berlaku, jadi langkahnya mulai lagi dari email lama. Bisa dipakai setelah 60 detik.
- Alamat baru dan langkahnya diingat satu jam, karena Android bisa menutup aplikasi saat orang membaca email. Ingatan itu hanya berlaku untuk akun yang memintanya.

## Nomor HP

Satu baris di Akun: "Nomor HP", "Segera hadir". Tidak bisa diketuk. Kehilangan email lama belum ada jalan keluarnya di aplikasi.

## Yang diatur pemilik di Supabase

"Secure email change" menyala, dan template "Change email address" menampilkan kode.

## Cek selesai

Tes untuk dua langkah, kode salah, alamat sendiri, alamat akun lain, kirim ulang, dan membuka lagi di tengah jalan. Lalu satu percobaan sungguhan di HP dengan dua email.
