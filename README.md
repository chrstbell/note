# Note.

Aplikasi catatan Android pribadi: folder, catatan kaya teks, checklist, gambar, label, arsip, Sampah, pencarian, dan pengingat berulang yang tersinkron satu arah ke Google Calendar. Dibuat dengan Flutter, Supabase, dan Google Sign-In.

## Download APK

<p align="center">
  <a href="https://github.com/chrstbell/note/releases/latest/download/app-release.apk">
    <img src="https://img.shields.io/badge/Download%20APK-Latest-4DB3F7?style=for-the-badge&logo=android&logoColor=white" alt="Download APK">
  </a>
  <a href="https://github.com/chrstbell/note/releases/latest">
    <img src="https://img.shields.io/badge/Release%20Notes-GitHub-141B34?style=for-the-badge&logo=github&logoColor=white" alt="Release notes">
  </a>
</p>

Tombol **Download APK** langsung mengunduh `app-release.apk` dari rilis terbaru. Tombol **Release Notes** membuka halaman rilis di GitHub. Jika repositori masih privat, buka sambil login ke akun GitHub yang punya akses.

## Fitur

- **Google Sign-In saja** — satu alur login juga meminta izin Google Calendar. Setelah masuk, aplikasi tetap bisa dipakai offline.
- **Folder satu tingkat** — kartu folder berwarna untuk memisahkan catatan. Menghapus folder memberi peringatan jelas; catatan di dalamnya pindah ke Sampah dan bisa dipulihkan.
- **Catatan** — judul, teks kaya (tebal, miring, garis bawah, coret, daftar poin/nomor, judul H1/H2, tautan, warna teks, dan perataan paragraf), checklist, gambar dari galeri/kamera, folder, sematan (pin), warna kartu, label, arsip, Sampah (pulihkan / hapus permanen / kosongkan), pencarian, bagikan teks, tema terang/gelap/sistem, dan tampilan grid masonry.
- **Pengingat berulang** — preset 1, 2, 3, 6, 8, 12 bulan atau kustom setiap N hari/minggu/bulan/tahun. Pengingat berulang terus sampai dimatikan, tetap berstatus "jatuh tempo" sampai ditandai selesai, lalu lanjut ke jadwal berikutnya.
  - Notifikasi lokal menjadwalkan 8 kemunculan berikutnya per catatan; tugas WorkManager periodik (12 jam) menambah antreannya selama aplikasi tertutup.
  - Satu pengingat per catatan. Mengubah pengingat memperbarui event Google Calendar yang sama; mematikan pengingat membatalkan notifikasi dan menghapus event; menyalakan lagi membuat event baru.
- **Google Calendar satu arah** — event 30 menit dalam UTC dengan `RRULE:FREQ=...;INTERVAL=n` dan `extendedProperties.private.note_app_note_id`. Scope: `https://www.googleapis.com/auth/calendar.events`.
- **Kartu Today** — hanya menampilkan checklist dari catatan mandiri yang terakhir diedit di Beranda (catatan di dalam folder tidak pernah ikut). Item yang belum selesai tampil lebih dulu; saat dicentang, item itu tidak dihapus, melainkan "tenggelam" keluar dari daftar terbuka dengan animasi halus dan dihitung selesai. Tombol panah di kartu menampilkan jumlah yang selesai (lencana navy) dan membuka tampilan **Selesai** berisi seluruh item yang sudah dicentang (dengan coretan); ketuk lagi untuk menutup, atau ketuk item yang selesai untuk mengembalikannya ke daftar terbuka. Jika semua item sudah selesai, kartu menampilkan baris "All done for today" / "Semua beres hari ini".
- **Pembaruan langsung di dalam aplikasi** — saat dibuka dan saat kembali ke depan (paling sering tiap 6 jam), aplikasi memeriksa rilis terbaru di GitHub Releases (`chrstbell/note`; bisa diganti lewat `--dart-define=UPDATE_REPO=owner/repo`). Jika ada versi lebih baru, Beranda menampilkan pemberitahuan dengan tombol **Unduh pembaruan**. Di Pengaturan ada satu tombol kotak **Pembaruan aplikasi** yang menampilkan status singkat (versi terbaru + ukuran file, progres unduhan, siap dipasang); mengetuknya membuka halaman khusus **Pembaruan** berisi versi terpasang dan versi terbaru, ukuran file APK (MB), catatan rilis, bilah progres dengan persentase dan jumlah MB yang sudah terunduh, serta tombol **Unduh pembaruan**, **Pasang pembaruan**, **Buka pengaturan**, dan **Periksa lagi**. APK diunduh langsung ke folder privat aplikasi, diperiksa ukurannya dan header ZIP-nya, lalu dipasang lewat pemasang paket Android (FileProvider `id.chrstbell.note.updates`). Jika Note belum diizinkan memasang aplikasi, aplikasi membuka layar izin *Install unknown apps* dan otomatis melanjutkan pemasangan begitu kembali setelah izin diberikan. Pemberitahuan Beranda bisa ditutup untuk rilis itu, tetapi pembaruan tetap tersedia lewat tombol di Pengaturan.
- **Widget layar utama** — enam widget dengan gaya yang sama seperti aplikasi (ikon Phosphor dan font Plus Jakarta Sans yang dirender sebagai bitmap agar tidak diganti Roboto oleh launcher). Latar kartu (86% opak) dan baris checklist (80% opak) dibuat translusen sehingga wallpaper tampak samar di belakangnya, dengan permukaan dan aksen yang mengikuti palet Material You / gaya sistem ponsel baik mode terang maupun gelap: di Android 14+ memakai token semantik sistem (`system_surface_container*`, `system_primary_container*`, `system_on_surface*`), di Android 12–13 memakai palet tonal `system_accent`/`system_neutral`; di versi lebih lama (termasuk mode gelap) tetap memakai palet biru/lime bawaan:
  - **Quick add (1×1)** — ubin kaca sistem dengan tombol plus bulat beraksen untuk langsung membuat catatan.
  - **New note (2×1)** — bilah kaca sistem dengan judul "New note" / "Catatan baru".
  - **Today (4×2)** — kartu kaca sistem berisi tanggal, judul, panah, dan checklist yang bisa digulir (semua item checklist ikut, bukan hanya baris yang muat di kartu). Mengetuk baris checklist (fill-in intent dipasang di root baris agar dikenali launcher) langsung mencentang/membatalkan item di widget lewat `TodayToggleReceiver` tanpa membuka aplikasi: nilai `checked`, `dirty`, dan `updated_at` ditulis ke database lokal `note.db`, snapshot widget diperbarui, lalu aplikasi memuat ulang dan menjadwalkan sinkronisasi saat kembali ke depan. Panah dengan lencana membuka/menutup daftar item selesai; tanpa item selesai, panah membuka catatan.
  - **Recent notes (4×2)** — kartu kaca sistem berisi judul, jumlah catatan, dan catatan terbaru.
  - **Today & notes (bisa diubah ukurannya)** — satu widget dengan tiga tampilan: bilah catat cepat saat tinggi < 150dp, kartu Today saat lebar < 220dp atau tinggi < 210dp, dan kartu berisi blok Today + catatan terbaru untuk ukuran lebih besar. Checklist Today di semua tampilan bisa digulir dan dicentang langsung dari widget. Ukuran minimum 110×40dp.
  - **Folders & notes (bisa diubah ukurannya)** — menampilkan folder dan catatan terbaru sekaligus: bilah berisi nama-nama folder saat tinggi < 150dp (ketuk untuk membuka Beranda), daftar berisi baris folder lalu catatan terbaru saat sempit (lebar < 220dp), dan kartu berisi chip folder (ketuk untuk langsung membuka folder tersebut; chip `+N` membuka Beranda) di atas catatan terbaru saat lebar dan tinggi. Ukuran minimum 110×40dp, default 4×2.
  - Snapshot widget dibangun di Dart (`lib/services/home_widget_service.dart`) dari data yang sama dengan Beranda: seluruh item checklist (yang belum selesai dikirim lebih dulu, lalu yang selesai; tanpa batas jumlah karena daftar Today bisa digulir), maksimal 6 catatan terbaru (hanya catatan mandiri), dan maksimal 12 folder beserta jumlah catatan aktifnya. Folder dan catatan di dalamnya tidak pernah tercampur: catatan folder hanya dihitung di foldernya. Snapshot dikirim ke `SharedPreferences` native `note_widget_data`.
- **Sinkronisasi multi-perangkat** — last-write-wins berdasarkan `updated_at` (epoch ms), tombstone untuk penghapusan, bucket privat `note-images` dengan path `<userId>/<imageId>.<ext>`, gambar diunduh saat pertama kali ditampilkan di perangkat baru.
- **Bahasa** — mengikuti bahasa sistem: Indonesia dan Inggris. Bahasa lain jatuh ke Inggris.
- **Desain** — mengikuti moodboard *Note App UI / App Design*: sapaan + avatar & tombol cari bulat di header, baris ilustrasi folder biru di "My folders" (dengan nama dan jumlah catatan di bawahnya), kartu "Today" lime berisi checklist, kartu catatan putih dua kolom di "Recent notes", dok pil putih mengambang dengan ikon tab biru aktif berdampingan dengan tombol tambah bulat gelap, layar onboarding dengan headline tebal, ilustrasi notebook & pena, tombol masuk pil biru, serta editor dengan pil "Back" putih, pil "Select all" gelap, checklist, pil meta, dan panel "Text format" navy (swatch warna, toolbar format, dan perataan dengan aksen biru). Palet biru langit `#4DB3F7` + lime `#C6F16D`, kanvas biru-putih `#F1F5FD`, tinta `#141B34`, font Plus Jakarta Sans, ikon Phosphor.

## Tampilan

<table>
  <tr>
    <td align="center"><img src="assets/screenshot/onboarding.png" width="250" alt="Onboarding"><br><sub>Onboarding / masuk</sub></td>
    <td align="center"><img src="assets/screenshot/home_light.png" width="250" alt="Beranda"><br><sub>Beranda</sub></td>
    <td align="center"><img src="assets/screenshot/editor_light.png" width="250" alt="Editor"><br><sub>Editor</sub></td>
  </tr>
</table>

Semua tangkapan layar ada di [`assets/screenshot`](assets/screenshot): beranda, pencarian, pengingat, pengaturan, halaman pembaruan, editor (terang/gelap/berwarna), folder, label, arsip, Sampah, serta berbagai sheet dan dialog. Gambar dibuat ulang dari widget asli lewat `GENERATE_SCREENSHOTS=1 flutter test test/screenshot_test.dart`.

Tema gelap: [Beranda](assets/screenshot/home_dark.png) · [Editor](assets/screenshot/editor_dark.png) · [Pencarian](assets/screenshot/search_dark.png) · [Pengingat](assets/screenshot/reminders_dark.png) · [Pengaturan](assets/screenshot/settings_dark.png).

## Teknologi

| Bagian | Pilihan |
| --- | --- |
| Aplikasi | Flutter 3.47.5 / Dart 3.13.4, Android saja (`id.chrstbell.note`, minSdk 24) |
| State | `provider` + `ChangeNotifier` |
| Lokal | `sqflite` (SQL manual), `shared_preferences` |
| Editor | `flutter_quill` |
| Backend | Supabase Auth (Google ID token), Postgres + RLS, Storage privat |
| Pengingat | `flutter_local_notifications`, `timezone`, `workmanager` |
| Lain-lain | `google_sign_in` 7, `http`, `image_picker`, `share_plus`, `connectivity_plus`, `intl` |

## Menyiapkan backend dan login

Panduan lengkap langkah demi langkah ada di [docs/SETUP.md](docs/SETUP.md). Ringkasnya:

1. **Supabase** — buat proyek, jalankan [`supabase/migrations/0001_init.sql`](supabase/migrations/0001_init.sql) di SQL Editor. Skrip ini membuat tabel, RLS, dan bucket privat `note-images` beserta policy-nya.
2. **Google Cloud** — aktifkan Google Calendar API, atur OAuth consent screen, lalu buat:
   - **Web application** OAuth client → pakai client ID-nya sebagai `GOOGLE_WEB_CLIENT_ID` (dipakai `google_sign_in` dan provider Google di Supabase).
   - **Android** OAuth client dengan package `id.chrstbell.note` dan SHA-1 sidik jari keystore (debug dan release/CI).
3. **Supabase Auth → Providers → Google** — aktifkan, isi Web client ID dan client secret. Tambahkan URL callback Supabase yang ditampilkan di halaman itu ke Authorized redirect URIs milik Web client.
4. **Variabel repositori GitHub** — buka *Settings → Secrets and variables → Actions → Variables* dan tambahkan:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
   - `GOOGLE_WEB_CLIENT_ID`
5. **Secret repositori GitHub** — tambahkan secret `ANDROID_DEBUG_KEYSTORE_BASE64` berisi base64 dari `%USERPROFILE%\.android\debug.keystore` agar APK CI ditandatangani dengan keystore yang sama seperti build lokal:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore"))
   ```

## Build lokal

```powershell
# 1. Salin konfigurasi lalu isi nilainya
Copy-Item env.example.json env.json

# 2. Jalankan aplikasi / build APK
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

Tanpa `env.json`, aplikasi tetap ter-compile dan menampilkan layar "Konfigurasi belum lengkap" alih-alih layar login.

> Catatan Windows: bila proyek berada di drive berbeda dari cache Pub, `android/gradle.properties` sudah mematikan kompilasi inkremental Kotlin (`kotlin.incremental=false`) agar build tidak gagal.

## CI dan rilis

`.github/workflows/android.yml` berjalan saat push ke `main`, pull request, dan tag `v*`:

- menulis `env.json` dari variabel repositori,
- memulihkan debug keystore stabil dari secret `ANDROID_DEBUG_KEYSTORE_BASE64` ke `signing/debug.keystore` dan memberikannya ke Gradle lewat `NOTE_KEYSTORE_FILE`, sehingga SHA-1 APK CI sama dengan build lokal dan tidak berubah tiap run,
- menjalankan `flutter analyze` dan `flutter test`,
- membangun `app-release.apk` (`--release`),
- mengunggah APK sebagai artifact `note-android-apk`,
- pada tag `v*`, melampirkan `app-release.apk` ke GitHub Release.

Pembaruan di dalam aplikasi membaca rilis **latest** di GitHub (`/repos/chrstbell/note/releases/latest`) dan membandingkan tag-nya dengan versi terpasang. Workflow tidak menaikkan nomor versi otomatis, jadi setiap rilis baru naikkan dulu `version:` di `pubspec.yaml`, lalu buat tag yang lebih tinggi dari versi sebelumnya. Versi aplikasi saat ini `1.0.9+10`, jadi rilis berikutnya (misalnya `1.0.10+11`) harus memakai tag `v1.0.10` atau lebih tinggi:

```powershell
# ubah pubspec.yaml menjadi: version: 1.0.10+11
git tag v1.0.10
git push origin v1.0.10
```

Setelah workflow selesai, pengguna versi lama akan melihat pemberitahuan pembaruan di Beranda dan bisa mengunduh serta memasangnya langsung dari aplikasi. Tag berawalan `v`, tanpa awalan `v`, atau dengan nomor build (`v1.0.2+3`) semuanya dikenali; nomor build ikut dibandingkan sehingga `1.0.2+3` lebih baru dari `1.0.2`.

Pemeriksaan pembaruan memakai GitHub API tanpa login, jadi repositori GitHub harus **publik** agar Releases bisa dibaca dari aplikasi. Selama repositori masih privat, halaman Release tetap bisa dibuka dan diunduh lewat browser yang sudah login ke GitHub, tetapi pembaruan di dalam aplikasi tidak akan menemukan rilis baru.

APK release ditandatangani dengan debug keystore stabil yang sama untuk build lokal dan CI (`ANDROID_DEBUG_KEYSTORE_BASE64`), agar SHA-1 Android OAuth client tidak berubah antar-build. Ganti `signingConfigs` di `android/app/build.gradle.kts` dengan keystore sendiri bila ingin menerbitkan ke Google Play. Pembaruan dalam aplikasi hanya bisa menimpa pemasangan yang ditandatangani dengan kunci yang sama, jadi pertahankan kunci yang sama antar-rilis.

## Struktur proyek

```
lib/
  main.dart                 # inisialisasi layanan dan menjalankan aplikasi
  app.dart                  # MaterialApp, tema, lokalisasi, routing akar
  core/                     # config, tema, pengulangan pengingat, format tanggal
  data/                     # model, SQLite, AppController (state + aksi)
  services/                 # auth Google, sinkronisasi Supabase, Calendar, notifikasi, WorkManager, widget, update_service (GitHub Releases + unduh APK)
  l10n/                     # app_en.arb, app_id.arb, hasil generate
  ui/
    screens/                # auth, setup, shell, home, folder, editor, pengingat, cari, arsip, sampah, label, pengaturan
    widgets/                # komponen bersama, kartu catatan, sheet folder/label/pengingat/aksi
android/app/src/main/kotlin/id/chrstbell/note/widgets/
                            # provider AppWidget, NoteWidgetRenderer (RemoteViews), NoteWidgetRemoteViewsService (daftar Today bisa digulir), WidgetPalette (warna dinamis), WidgetText (teks bitmap Plus Jakarta Sans)
android/app/src/main/kotlin/id/chrstbell/note/UpdaterBridge.kt
                            # jembatan kanal updater: folder unduhan, izin, peluncur pemasang APK via FileProvider
android/app/src/main/res/   # layout widget_*.xml (runtime tanpa TextView + preview_* untuk pemilih), drawable, string EN/ID, xml/update_paths.xml
supabase/migrations/        # skema + RLS + storage
test/                       # unit test pengingat, event Calendar, lokalisasi + smoke test alur UI dan snapshot widget
```

## Batasan yang diketahui

- Hanya Android.
- Satu pengingat per catatan.
- Sinkronisasi Google Calendar hanya satu arah (aplikasi → Google Calendar).
- Gambar yang dibuat di perangkat lain baru diunduh saat catatan dibuka/ditampilkan dan perangkat sedang online.
- Setelah sign out, antrean perubahan lokal milik akun tersebut tetap tersimpan di perangkat dan disinkronkan lagi saat akun yang sama masuk kembali.
- Pembaruan dalam aplikasi memerlukan rilis GitHub yang sudah dipublikasikan (bukan draft/prerelease) dengan aset `app-release.apk` dan tag versi yang lebih tinggi dari versi terpasang. Selama belum ada rilis seperti itu, pemeriksaan berjalan diam-diam dan Pengaturan menampilkan "sudah versi terbaru" atau pesan gagal saat diperiksa manual.
