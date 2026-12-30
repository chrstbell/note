# Panduan penyiapan Note.

Panduan ini menjelaskan semua langkah sekali-jalan di luar kode agar login Google, sinkronisasi Supabase, dan sinkronisasi Google Calendar berfungsi. Aplikasi tetap bisa di-build tanpa langkah ini, tetapi akan menampilkan layar **"Konfigurasi belum lengkap"**.

## Ringkasan yang dibutuhkan

| Nilai | Dari mana | Dipakai untuk |
| --- | --- | --- |
| `SUPABASE_URL` | Supabase → Project Settings → API | Klien Supabase |
| `SUPABASE_ANON_KEY` | Supabase → Project Settings → API (anon/publishable key) | Klien Supabase |
| `GOOGLE_WEB_CLIENT_ID` | Google Cloud → Credentials → OAuth client (Web application) | `google_sign_in` di aplikasi dan provider Google di Supabase |

Tiga nilai itu disimpan di file lokal `env.json` (tidak di-commit) dan di **Repository variables** GitHub untuk CI.

---

## 1. Supabase

### 1.1 Buat proyek

1. Masuk ke [supabase.com/dashboard](https://supabase.com/dashboard), buat proyek baru (region terdekat, misalnya Singapore).
2. Buka **Project Settings → API** (atau **Data API**):
   - Salin **Project URL** → `SUPABASE_URL`
   - Salin **anon / publishable key** → `SUPABASE_ANON_KEY`
   - Jangan pernah memakai `service_role` key di aplikasi.

### 1.2 Jalankan skema

Buka **SQL Editor → New query**, tempel seluruh isi [`supabase/migrations/0001_init.sql`](../supabase/migrations/0001_init.sql), lalu **Run**.

Skrip itu membuat:

- Tabel `folders`, `labels`, `notes`, `checklist_items`, `note_images`, `note_labels` dengan timestamp epoch milidetik (`bigint`), kolom `deleted` untuk tombstone, dan kolom pengingat + `google_event_id` / `google_dirty` di `notes`.
- Index untuk query sinkronisasi per `(user_id, updated_at, ...)`.
- **Row Level Security** di semua tabel: pengguna hanya bisa membaca dan mengubah baris miliknya (`auth.uid() = user_id`).
- Bucket Storage **privat** `note-images` (batas 10 MB, hanya tipe gambar) dengan policy yang hanya mengizinkan pemilik folder `<user_id>/...`.

Jika memakai Supabase CLI, `supabase db push` juga bisa dipakai sebagai gantinya.

### 1.3 Aktifkan Google sebagai provider Auth

1. Buka **Authentication → Providers → Google** dan aktifkan.
2. Isi **Client ID** dan **Client Secret** dari OAuth client tipe *Web application* di Google Cloud (lihat langkah 2.3).
3. Salin **Callback URL (for OAuth)** yang ditampilkan Supabase, bentuknya:

   ```
   https://<project-ref>.supabase.co/auth/v1/callback
   ```

4. URL itu akan ditambahkan ke **Authorized redirect URIs** milik Web client di langkah 2.3.
5. Di **Authentication → URL Configuration**, biarkan Site URL sesuai default (tidak dipakai untuk login native).
6. Jika login dari Android memunculkan error nonce/`Invalid ID token`, buka pengaturan provider Google di Supabase dan aktifkan opsi untuk melewati pemeriksaan nonce (atau pastikan Web client ID sama persis di Supabase, `env.json`, dan GitHub variables).

> Login di aplikasi memakai `signInWithIdToken` (ID token dari Google Sign-In native), bukan browser redirect. Karena itu tidak ada URL redirect tambahan yang dipanggil aplikasi.

---

## 2. Google Cloud

### 2.1 Aktifkan API

1. Buka [console.cloud.google.com](https://console.cloud.google.com), buat atau pilih proyek (pastikan nama proyek tampil di bagian atas).
2. Buka [Google Calendar API → Library](https://console.cloud.google.com/apis/library/calendar-json.googleapis.com) (atau **APIs & Services → Library**, cari **Google Calendar API**), lalu klik **Enable** / **Aktifkan**.

### 2.2 Google Auth Platform (Branding, Audience, Data Access)

Pada Console terbaru, pengaturan OAuth consent screen ada di menu **Google Auth Platform**.

1. Buka [Google Auth Platform → Overview](https://console.cloud.google.com/auth/overview), klik **Get started**:
   - **App information**: isi nama aplikasi `Note` dan email dukungan (email Anda).
   - **Audience**: pilih **External** (jangan Internal, agar akun Gmail pribadi bisa login).
   - **Contact information**: isi email Anda, setujui kebijakan, lalu **Create**.
2. Buka [Audience](https://console.cloud.google.com/auth/audience) → bagian **Test users** → **Add users** → masukkan alamat Gmail yang akan dipakai login. Selama status masih **Testing**, hanya akun yang terdaftar di sini yang diizinkan login.
3. Buka [Data Access](https://console.cloud.google.com/auth/scopes) → **Add or remove scopes** → centang `https://www.googleapis.com/auth/calendar.events` (bisa juga ketik `calendar.events` di kotak filter) → **Update** → **Save**.
4. Scope Calendar bersifat sensitif; untuk penggunaan pribadi dengan akun test, aplikasi tetap berfungsi dalam status **Testing** tanpa perlu verifikasi Google. Jika nanti ingin dipakai banyak akun, klik **Publish app** (bisa diminta verifikasi).

### 2.3 Buat OAuth client

Buka [Google Auth Platform → Clients](https://console.cloud.google.com/auth/clients), lalu **Create client**.

**a. Web application** (wajib, untuk `GOOGLE_WEB_CLIENT_ID`)

- Name: `Note Web (Supabase)`
- Authorized redirect URIs: tambahkan `https://<project-ref>.supabase.co/auth/v1/callback` (dari langkah 1.3)
- Simpan **Client ID** dan **Client Secret**:
  - Client ID → `GOOGLE_WEB_CLIENT_ID` di `env.json` / GitHub variables, dan **Client ID** di Supabase Auth → Google.
  - Client Secret → hanya di Supabase Auth → Google (jangan di aplikasi).

**b. Android** (wajib, agar Google Sign-In diterima di perangkat)

- Name: `Note Android`
- Package name: `id.chrstbell.note`
- SHA-1 certificate fingerprint: sidik jari keystore yang dipakai menandatangani APK.

```powershell
# Debug keystore (dipakai juga untuk APK release lokal & CI saat ini,
# karena build.gradle.kts menandatangani release dengan konfigurasi debug)
keytool -list -v `
  -keystore "$env:USERPROFILE\.android\debug.keystore" `
  -alias androiddebugkey -storepass android -keypass android
```

Salin baris **SHA1** (format `AA:BB:...`) ke form Android client. Ulangi langkah ini jika suatu saat Anda memakai keystore rilis sendiri atau Google Play App Signing (SHA-1 berbeda per keystore).

> Google Cloud Console sering menampilkan client ID Web/Android baru beberapa menit setelah dibuat. Jika login gagal dengan error `DEVELOPER_ERROR` (kode 10), tunggu sebentar lalu coba lagi, dan pastikan package + SHA-1 persis sama.

---

## 3. Konfigurasi lokal

```powershell
Copy-Item env.example.json env.json
```

Isi `env.json`:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<anon/publishable key>",
  "GOOGLE_WEB_CLIENT_ID": "<...>.apps.googleusercontent.com"
}
```

`env.json` sudah ada di `.gitignore` dan **tidak boleh di-commit**. Variabel juga bisa diberikan lewat `--dart-define=NAMA=nilai` tanpa file.

Jalankan:

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json
```

APK release:

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

Hasil: `build\app\outputs\flutter-apk\app-release.apk`.

Tanpa `env.json`, aplikasi tetap ter-build dan menampilkan daftar variabel yang belum diisi.

---

## 4. GitHub Actions dan rilis

1. Buat repositori publik `note` di akun GitHub `chrstbell` (kosong, tanpa README), lalu push proyek ini.
2. Di repositori: **Settings → Secrets and variables → Actions → Variables**, tambahkan:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
   - `GOOGLE_WEB_CLIENT_ID`

   Workflow juga menerima nilai yang sama dari **Secrets** bila Anda lebih suka menyimpannya di sana.
3. Tambahkan secret **`ANDROID_DEBUG_KEYSTORE_BASE64`** di *Settings → Secrets and variables → Actions → Secrets*. Isinya base64 dari debug keystore lokal agar APK CI memakai kunci yang sama dengan build lokal (SHA-1 tidak berubah tiap run):

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore"))
   ```

   Salin hasilnya ke nilai secret. Workflow memulihkan file itu ke `signing/debug.keystore` di workspace lalu memberikannya ke Gradle lewat `NOTE_KEYSTORE_FILE` sebelum build. Build lokal memakai `~/.android/debug.keystore` secara default, jadi keduanya memakai kunci yang sama.
4. Workflow [`.github/workflows/android.yml`](../.github/workflows/android.yml) berjalan pada push ke `main`, pull request, dan tag `v*`:
   - menulis `env.json` dari variabel di atas,
   - memulihkan debug keystore dari secret `ANDROID_DEBUG_KEYSTORE_BASE64` ke `signing/debug.keystore` dan menampilkan SHA-1-nya di log,
   - `flutter gen-l10n`, `flutter analyze`, `flutter test`,
   - `flutter build apk --release --dart-define-from-file=env.json`,
   - mengunggah artifact `note-android-apk`,
   - pada tag `v*`, membuat GitHub Release dan melampirkan APK.
5. Rilis:

   ```powershell
   git tag v1.0.0
   git push origin v1.0.0
   ```

   Karena CI memakai debug keystore yang sama dengan laptop, SHA-1 APK artifact/release juga sama dengan build lokal. Pastikan SHA-1 debug keystore itu sudah terdaftar di OAuth client Android (`id.chrstbell.note`). Untuk Play Store, gunakan keystore rilis sendiri di bawah.

### Memakai keystore rilis sendiri (opsional)

1. Buat keystore: `keytool -genkey -v -keystore note-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias note`.
2. Tambahkan `signingConfigs { create("release") { ... } }` di `android/app/build.gradle.kts` dan arahkan `buildTypes.release` ke situ; simpan path/password di `android/key.properties` (sudah di-ignore) atau secrets CI.
3. Ambil SHA-1 keystore itu dan daftarkan sebagai OAuth client Android baru di Google Cloud.

---

## 5. Menguji setelah terpasang

1. **Login**: tombol *Lanjutkan dengan Google* → pilih akun → setujui izin Google Calendar. Jika izin Calendar ditolak, login tetap berhasil dan Calendar bisa dihubungkan nanti dari **Pengaturan**.
2. **Catatan offline**: aktifkan mode pesawat, buat/ubah catatan, lalu nyalakan internet — status sinkronisasi di Beranda akan kembali normal.
3. **Pengingat**: buat catatan → ikon lonceng → atur pengingat (mis. 3 bulan) → izinkan notifikasi. Notifikasi lokal dijadwalkan untuk 8 kemunculan berikutnya. Jika Calendar terhubung, event 30 menit UTC berulang muncul di Google Calendar dengan `note_app_note_id` di extended properties.
4. **Tandai selesai**: dari tab Pengingat, tombol *Tandai selesai* menghapus status jatuh tempo dan seri berlanjut ke jadwal berikutnya.
5. **Dua perangkat**: masuk dengan akun yang sama di perangkat lain; catatan, folder, label, checklist, dan gambar akan diunduh dan gambar diambil saat pertama kali ditampilkan.

## Masalah umum

| Gejala | Penyebab umum | Solusi |
| --- | --- | --- |
| `ApiException: 10` saat login | SHA-1 / package name tidak cocok | Periksa OAuth client Android dan keystore yang menandatangani APK |
| `Google did not return an ID token` | `GOOGLE_WEB_CLIENT_ID` salah atau tipe client bukan Web | Pakai Client ID Web application |
| Supabase menolak ID token | Client ID di Supabase berbeda dengan `GOOGLE_WEB_CLIENT_ID`, atau nonce | Samakan Client ID; cek opsi nonce di provider Google Supabase |
| Sync gagal `new row violates row-level security` | Migrasi belum dijalankan lengkap | Jalankan ulang `0001_init.sql` |
| Event Calendar tidak muncul | Google Calendar API belum diaktifkan / izin belum diberikan | Aktifkan API; hubungkan ulang Calendar dari Pengaturan |
| Reconnect Calendar diminta | Refresh token dicabut atau sesi Google kedaluwarsa | Tekan *Hubungkan ulang* di banner tab Pengingat atau Pengaturan |
| Reminder hanya berhenti setelah 8 kemunculan | Tugas top-up WorkManager dimatikan sistem (hemat baterai) | Izinkan WorkManager/background activity untuk aplikasi; buka aplikasi agar antrean diisi ulang |
| Build Gradle gagal di Windows dengan `Could not close incremental caches` | Cache Pub dan proyek di drive berbeda | Sudah diatasi lewat `kotlin.incremental=false` di `android/gradle.properties`; jangan hapus baris itu |
