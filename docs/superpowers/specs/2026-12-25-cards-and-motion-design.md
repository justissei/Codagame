# Kartu, garis progres, dan gerak

Disetujui pemilik 2026-12-25.

**Kenapa:** tampilan sekarang terasa kaku dan kotak, dan Jalur tidak menunjukkan sudah sampai mana. Nama di roadmap adalah kelas, dan isinya modul (sama dengan pelajaran yang sekarang).

**Bukan tujuan:** kunci pelajaran dan ujian, toko, isi kelas baru, gambar buatan untuk tiap kelas.

## Pilihan cara
- **Bawaan Flutter (dipilih):** `Hero` untuk ikon yang membesar, rute sendiri untuk tarik ke bawah, `ButtonStyle` untuk efek tekan. Tanpa library.
- Paket `animations`: kartu yang melebar jadi halaman sudah jadi, tapi tarik ke bawah tetap ditulis sendiri dan menambah library.
- Halaman yang digambar di atas layar tanpa rute: gerakannya bebas, tapi tombol kembali dan alamat halaman jadi urusan sendiri.

## Aturan gerak (`lib/theme/motion.dart`)
1. Tidak ada gerak linear: mulai cepat, berhenti pelan.
2. Isi daftar muncul berurutan, selisih 35 ms, paling banyak delapan langkah.
3. Yang ditekan mengecil ke 0,96 lalu memantul balik.
4. 200 sampai 300 ms. Pengecualian: teks pembuka, kotak hadiah (500 ms), dan baris parsons (400 ms).
5. Dialog dan pilihan roadmap membesar dari tombol yang diketuk.

Semua langsung tampil kalau animasi HP dimatikan.

## Bentuk
Kartu 16, tombol dan isian 12, ubin dan bar 4. Tab bar membulat 20 di dua sudut atas; selebar layar, karena "Pengaturan" tidak muat di bar yang mengambang. Pil bergeser ke tab yang dibuka.

## Jalur dan halaman kelas
- Judul bagian bernomor bukan kartu. Tiap kelas satu kartu per baris, dengan garis di kirinya. Garis di bawah sebuah kelas terisi sebanyak pelajaran yang selesai.
- Ketuk kartu: ikonnya membesar jadi kepala halaman. Tarik ke bawah dari ujung atas, atau ketuk kembali, untuk menutup.
- Halaman kelas: ikon, judul, deskripsi, bar kemajuan, daftar pelajaran, tombol "Mulai belajar" atau "Lanjutkan belajar" di bawah.
- Kelas "Segera hadir" bisa dibuka, isinya deskripsi saja.

## Badge, angka, skeleton, pembuka
- Badge memantul masuk, cuma kalau ada yang bisa dilakukan: kotak siap dibuka, XP dobel siap, kelas baru.
- Bar dan angkanya naik bareng ke nilai baru. Pembaca layar langsung mendengar nilai akhirnya.
- Skeleton cuma di tempat yang memang menunggu: membuka aplikasi dan hasil kode.
- Layar sistem Android polos, lalu "Kodelima" diketik sekitar setengah detik sambil aplikasi memuat.

## Urutan
1. Bentuk, gerak dasar, tab bar, pembuka.
2. Kartu, halaman kelas, garis.
3. Badge, angka naik, skeleton.
