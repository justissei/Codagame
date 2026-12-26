# Kodelima

Aplikasi buat belajar bikin web dari nol: HTML, CSS, lalu JavaScript. Satu pelajaran 3 sampai 5 menit, di HP Android.

Dibangun pakai Flutter. Versi web aplikasinya dibekukan; web nanti cuma landing page tempat download aplikasi.

## Pasang alat (Linux, sekali saja)

1. Java 21 (butuh sudo). Dengan Java 17, membuat APK rilis gagal:

   ```sh
   sudo pacman -S --needed jdk21-openjdk
   ```

2. Flutter:

   ```sh
   git clone -b stable --depth 1 https://github.com/flutter/flutter.git ~/development/flutter
   ```

3. Android SDK tanpa Android Studio. Unduh "command line tools only" untuk Linux dari developer.android.com/studio, lalu ekstrak ke `~/Android/Sdk/cmdline-tools/latest`. Setelah itu:

   ```sh
   sdkmanager "platform-tools" "platforms;android-36" "platforms;android-37.0" "build-tools;36.0.0"
   ```

   Kalau `flutter doctor` minta versi lain, pasang versi yang dia sebut.

4. Tambahkan ke `~/.config/fish/config.fish` (fish):

   ```fish
   set -gx ANDROID_HOME $HOME/Android/Sdk
   set -gx CHROME_EXECUTABLE /usr/bin/chromium
   fish_add_path $HOME/development/flutter/bin $ANDROID_HOME/platform-tools $ANDROID_HOME/cmdline-tools/latest/bin
   ```

   Pakai zsh? Isi yang sama dalam bentuk `export` di `~/.zshrc`.

5. Kalau ada lebih dari satu Java di laptop, suruh Flutter memakai Java 21:

   ```sh
   flutter config --jdk-dir /usr/lib/jvm/java-21-openjdk
   ```

6. Setujui lisensi Android, lalu cek:

   ```sh
   flutter doctor --android-licenses
   flutter doctor
   ```

   Flutter, Android toolchain, dan Chrome harus centang. Peringatan soal Linux desktop atau Android Studio boleh diabaikan.

## Jalankan

Ambil dependensi dulu: `flutter pub get`.

Lalu buat file kunci Supabase (cukup sekali): `cp .env.example .env`, dan isi dua barisnya. File `.env` tidak ikut ter-commit. Perintah `flutter run` tanpa `--dart-define-from-file=.env` tetap jalan, tapi aplikasinya tidak punya login.

**Di browser:**

```sh
flutter run -d chrome --dart-define-from-file=.env
```

**Di HP Android lewat kabel:**

1. Nyalakan Opsi pengembang: Setelan → Tentang ponsel → ketuk "Nomor build" 7 kali.
2. Di Opsi pengembang, nyalakan "USB debugging".
3. Colok HP ke laptop, izinkan saat HP bertanya.
4. Cek HP terbaca: `flutter devices`
5. Jalankan: `flutter run --dart-define-from-file=.env`

**Di HP tanpa kabel (wireless debugging, Android 11 ke atas):** nyalakan "Wireless debugging" di Opsi pengembang, pilih "Pair device with pairing code", lalu:

```sh
adb pair IP:PORT_PAIRING      # masukkan kode dari HP
adb connect IP:PORT           # port yang tampil di layar Wireless debugging
flutter run --dart-define-from-file=.env
```

**Di emulator Android (tanpa HP):** pasang sekali:

```sh
sdkmanager "emulator" "system-images;android-36;google_apis;x86_64"
avdmanager create avd -n codagame_pixel -k "system-images;android-36;google_apis;x86_64" -d pixel_7
```

Lalu di VS Code: klik nama perangkat di pojok kanan bawah, pilih `codagame_pixel`, tekan F5. Atau dari terminal: `flutter emulators --launch codagame_pixel`, lalu `flutter run --dart-define-from-file=.env`. Boot pertama lambat dan kadang muncul "System UI isn't responding"; pilih "Wait".

Saat aplikasi jalan, tekan `r` untuk hot reload (perubahan langsung muncul) dan `R` untuk restart penuh.

## Cek sebelum commit

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

Ketiganya harus lolos. Tes pengecek kode memakai Chromium. Kalau belum ada: `sudo pacman -S chromium`.

## Menjaga forum

Semuanya lewat dashboard Supabase, menu Table Editor:

1. Buka `forum_reports`. Isi pesan yang dilaporkan ada di `body` dan alasannya di `reason`. Baris tanpa `post_id`, `reply_id`, dan `body` berarti yang dilaporkan orangnya; cari `about` di `forum_members`.
2. Pesan atau pertanyaan yang dilaporkan tiga orang tersembunyi sendiri. Kalau ternyata tidak melanggar, ubah `hidden` jadi `false` di `forum_posts` atau `forum_replies`. Kalau melanggar, hapus barisnya.
3. Untuk melarang seseorang menulis, ubah `can_write` jadi `false` di `forum_members`. Orang itu masih bisa membaca.
4. Pertanyaan bisa punya foto. Nama filenya ada di kolom `picture` di `forum_posts`, dan fotonya bisa dibuka di menu Storage, `forum-photos`. Kalau baris pertanyaannya dihapus dari dashboard, hapus juga filenya di sana. Yang dihapus penulisnya lewat aplikasi sudah ikut terhapus.

Belum ada pemberitahuan waktu laporan masuk, jadi `forum_reports` perlu dibuka sendiri secara rutin.

## Dokumen lain

- `CLAUDE.md`: brief proyek dan aturan main.
- `PROGRESS.md`: apa yang sudah dan belum selesai.
- `DECISIONS.md`: keputusan teknis dan alasannya.
