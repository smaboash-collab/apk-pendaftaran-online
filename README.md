# Pendaftaran Online

Aplikasi Flutter Android untuk pendaftaran online, dengan REST API Node.js,
Express, dan MySQL. Pendaftar dapat membuat akun, mengirim formulir, serta
melihat status. Admin dapat meninjau dan menerima atau menolak pendaftaran.

## Menyiapkan database

Jalankan MySQL (misalnya melalui XAMPP atau Laragon), lalu impor
[`backend/schema.sql`](backend/schema.sql) lewat phpMyAdmin atau MySQL CLI.
Jika database versi sebelumnya sudah berisi data, **jangan impor skema awal
ulang**. Terapkan migrasi satu kali lewat phpMyAdmin atau PowerShell:

```powershell
Get-Content .\backend\migrations\001_detail_pendaftaran_dan_berkas.sql -Raw |
  & "C:\xampp\mysql\bin\mysql.exe" -u root
```

Migrasi menambahkan kolom data pendaftar dan tabel berkas tanpa menghapus
pendaftaran yang sudah tersimpan.

## Menjalankan API

```powershell
cd backend
npm install
Copy-Item .env.example .env
```

Isi `backend/.env` dengan kredensial MySQL dan secret acak minimal 32 karakter.
Jalankan API:

```powershell
npm start
```

API berjalan di `http://localhost:3000`. Endpoint pendaftaran admin tidak
tersedia untuk publik: buat akun biasa dari aplikasi, lalu ubah rolenya secara
manual di database:

```sql
UPDATE users SET role = 'admin' WHERE email = 'admin@contoh.com';
```

Pendaftar wajib melengkapi tempat dan tanggal lahir, agama, data saudara,
sekolah asal, serta nama, pekerjaan, dan penghasilan ayah/ibu. Unggah Kartu
Keluarga, ijazah terakhir, dan pas foto (masing-masing maksimal 5 MB).
Kartu Keluarga dan ijazah menerima PDF/JPG/PNG; pas foto menerima JPG/PNG.
Berkas disimpan di `backend/uploads`, tidak diekspos sebagai file publik, dan
hanya dapat diunduh melalui endpoint admin yang memerlukan login. Admin dapat
melihat data lengkap pendaftar dan mengunduh berkas melalui panel admin.

## Menjalankan aplikasi Android

Di terminal lain, dari folder utama proyek:

```powershell
flutter pub get
flutter run
```

Alamat API default aplikasi adalah `http://10.0.2.2:3000`, khusus Android
emulator. Untuk perangkat Android fisik, perangkat dan komputer harus berada di
jaringan Wi-Fi yang sama; jalankan Flutter dengan alamat IP komputer:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:3000
```

Ganti alamat contoh dengan alamat IP komputer Anda. Untuk build APK:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://domain-api-anda
```

APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`. Konfigurasi
Android mengizinkan HTTP untuk pengembangan lokal; gunakan HTTPS untuk
penggunaan produksi dan jangan publikasikan kredensial `.env`.

## Pengujian dan pemeriksaan

```powershell
flutter analyze
flutter test
```

API menyediakan `POST /register`, `POST /login`, `POST /pendaftaran`,
`GET /pendaftaran/saya`, `GET /admin/pendaftaran`, dan
`PUT /admin/pendaftaran/:id`. Unduhan berkas tersedia di
`GET /admin/pendaftaran/:id/berkas/:jenis`. Endpoint selain registrasi dan login
memerlukan JWT; endpoint admin memerlukan role `admin`.
