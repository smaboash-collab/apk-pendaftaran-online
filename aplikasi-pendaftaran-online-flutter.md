# Aplikasi Pendaftaran Online (Flutter + Backend + MySQL)

Panduan membuat aplikasi pendaftaran online berbasis mobile (APK) dengan Flutter, backend REST API (Node.js + Express), database MySQL, serta role **user** dan **admin**.

---

## 1. Arsitektur

```
Flutter (APK)  →  REST API (Node.js + Express)  →  MySQL
```

| Role  | Fitur |
|-------|-------|
| User  | Registrasi akun, login, isi formulir pendaftaran, lihat status pendaftaran |
| Admin | Login, lihat semua pendaftar, setujui atau tolak pendaftaran |

---

## 2. Persiapan

- Flutter SDK
- Android Studio (emulator) atau HP Android asli
- Node.js dan npm
- MySQL (bisa lewat XAMPP / Laragon)

---

## 3. Database MySQL

```sql
CREATE DATABASE pendaftaran;
USE pendaftaran;

CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nama VARCHAR(100) NOT NULL,
  email VARCHAR(100) UNIQUE NOT NULL,
  password VARCHAR(255) NOT NULL,
  role ENUM('user','admin') DEFAULT 'user',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE pendaftaran (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  nama_lengkap VARCHAR(100),
  nik VARCHAR(20),
  alamat TEXT,
  no_hp VARCHAR(20),
  status ENUM('menunggu','diterima','ditolak') DEFAULT 'menunggu',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);
```

---

## 4. Backend (Node.js + Express)

Install:

```bash
mkdir backend && cd backend
npm init -y
npm i express mysql2 bcryptjs jsonwebtoken cors
```

File `server.js`:

```js
const express = require('express');
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

const SECRET = 'ganti_dengan_secret_kuat';
const db = mysql.createPool({
  host: 'localhost', user: 'root', password: '', database: 'pendaftaran'
});

// Middleware autentikasi
function auth(roleWajib) {
  return (req, res, next) => {
    const token = (req.headers.authorization || '').split(' ')[1];
    try {
      const data = jwt.verify(token, SECRET);
      if (roleWajib && data.role !== roleWajib)
        return res.status(403).json({ pesan: 'Akses ditolak' });
      req.user = data;
      next();
    } catch {
      res.status(401).json({ pesan: 'Token tidak valid' });
    }
  };
}

// Registrasi akun
app.post('/register', async (req, res) => {
  const { nama, email, password } = req.body;
  const hash = await bcrypt.hash(password, 10);
  try {
    await db.query('INSERT INTO users (nama,email,password) VALUES (?,?,?)',
      [nama, email, hash]);
    res.json({ pesan: 'Registrasi berhasil' });
  } catch {
    res.status(400).json({ pesan: 'Email sudah terdaftar' });
  }
});

// Login (user & admin)
app.post('/login', async (req, res) => {
  const { email, password } = req.body;
  const [rows] = await db.query('SELECT * FROM users WHERE email=?', [email]);
  if (!rows.length || !(await bcrypt.compare(password, rows[0].password)))
    return res.status(401).json({ pesan: 'Email atau password salah' });
  const u = rows[0];
  const token = jwt.sign({ id: u.id, role: u.role }, SECRET, { expiresIn: '7d' });
  res.json({ token, role: u.role, nama: u.nama });
});

// User: kirim pendaftaran
app.post('/pendaftaran', auth('user'), async (req, res) => {
  const { nama_lengkap, nik, alamat, no_hp } = req.body;
  await db.query(
    'INSERT INTO pendaftaran (user_id,nama_lengkap,nik,alamat,no_hp) VALUES (?,?,?,?,?)',
    [req.user.id, nama_lengkap, nik, alamat, no_hp]);
  res.json({ pesan: 'Pendaftaran terkirim' });
});

// User: lihat pendaftaran sendiri
app.get('/pendaftaran/saya', auth('user'), async (req, res) => {
  const [rows] = await db.query('SELECT * FROM pendaftaran WHERE user_id=?', [req.user.id]);
  res.json(rows);
});

// Admin: lihat semua pendaftaran
app.get('/admin/pendaftaran', auth('admin'), async (req, res) => {
  const [rows] = await db.query('SELECT * FROM pendaftaran ORDER BY created_at DESC');
  res.json(rows);
});

// Admin: ubah status
app.put('/admin/pendaftaran/:id', auth('admin'), async (req, res) => {
  await db.query('UPDATE pendaftaran SET status=? WHERE id=?', [req.body.status, req.params.id]);
  res.json({ pesan: 'Status diperbarui' });
});

app.listen(3000, () => console.log('API jalan di port 3000'));
```

Jalankan: `node server.js`

### Membuat akun admin

Daftar dulu lewat endpoint `/register` (atau halaman registrasi di aplikasi), lalu ubah role di MySQL:

```sql
UPDATE users SET role='admin' WHERE email='admin@contoh.com';
```

### Daftar endpoint

| Method | Endpoint | Role | Fungsi |
|--------|----------|------|--------|
| POST | `/register` | publik | Buat akun |
| POST | `/login` | publik | Login, mengembalikan token dan role |
| POST | `/pendaftaran` | user | Kirim formulir |
| GET | `/pendaftaran/saya` | user | Lihat riwayat sendiri |
| GET | `/admin/pendaftaran` | admin | Lihat semua pendaftar |
| PUT | `/admin/pendaftaran/:id` | admin | Ubah status (diterima/ditolak) |

---

## 5. Flutter

Buat project dan install package:

```bash
flutter create pendaftaran_online
cd pendaftaran_online
flutter pub add http shared_preferences
```

### Struktur folder `lib/`

```
lib/
├── main.dart
├── services/
│   └── api_service.dart
└── screens/
    ├── login_page.dart
    ├── register_page.dart
    ├── form_pendaftaran_page.dart
    └── admin_page.dart
```

### `lib/services/api_service.dart`

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Emulator Android: 10.0.2.2 | HP asli: IP laptop, mis. 192.168.1.5
  static const baseUrl = 'http://10.0.2.2:3000';

  static Future<Map<String, String>> _headers() async {
    final p = await SharedPreferences.getInstance();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${p.getString('token') ?? ''}',
    };
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}));
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) {
      final p = await SharedPreferences.getInstance();
      await p.setString('token', data['token']);
      await p.setString('role', data['role']);
    }
    return {'ok': res.statusCode == 200, ...data};
  }

  static Future<bool> register(String nama, String email, String password) async {
    final res = await http.post(Uri.parse('$baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nama': nama, 'email': email, 'password': password}));
    return res.statusCode == 200;
  }

  static Future<bool> kirimPendaftaran(Map<String, String> data) async {
    final res = await http.post(Uri.parse('$baseUrl/pendaftaran'),
        headers: await _headers(), body: jsonEncode(data));
    return res.statusCode == 200;
  }

  static Future<List<dynamic>> pendaftaranSaya() async {
    final res = await http.get(Uri.parse('$baseUrl/pendaftaran/saya'),
        headers: await _headers());
    return jsonDecode(res.body);
  }

  static Future<List<dynamic>> semuaPendaftaran() async {
    final res = await http.get(Uri.parse('$baseUrl/admin/pendaftaran'),
        headers: await _headers());
    return jsonDecode(res.body);
  }

  static Future<void> ubahStatus(int id, String status) async {
    await http.put(Uri.parse('$baseUrl/admin/pendaftaran/$id'),
        headers: await _headers(), body: jsonEncode({'status': status}));
  }
}
```

### `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'screens/login_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pendaftaran Online',
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: const LoginPage(),
      );
}
```

### `lib/screens/login_page.dart`

Mengarahkan pengguna sesuai role setelah login.

```dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'register_page.dart';
import 'form_pendaftaran_page.dart';
import 'admin_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool loading = false;

  Future<void> _login() async {
    setState(() => loading = true);
    final r = await ApiService.login(email.text.trim(), pass.text);
    setState(() => loading = false);
    if (!mounted) return;
    if (r['ok'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => r['role'] == 'admin'
              ? const AdminPage()
              : const FormPendaftaranPage(),
        ),
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r['pesan'] ?? 'Gagal login')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          TextField(
              controller: email,
              decoration: const InputDecoration(labelText: 'Email')),
          TextField(
              controller: pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 20),
          ElevatedButton(
              onPressed: loading ? null : _login,
              child: Text(loading ? 'Memuat...' : 'Masuk')),
          TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RegisterPage())),
            child: const Text('Belum punya akun? Daftar'),
          ),
        ]),
      ),
    );
  }
}
```

### `lib/screens/register_page.dart`

```dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nama = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();

  Future<void> _daftar() async {
    final ok = await ApiService.register(
        nama.text.trim(), email.text.trim(), pass.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Registrasi berhasil, silakan login' : 'Registrasi gagal')));
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrasi Akun')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          TextField(
              controller: nama,
              decoration: const InputDecoration(labelText: 'Nama')),
          TextField(
              controller: email,
              decoration: const InputDecoration(labelText: 'Email')),
          TextField(
              controller: pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _daftar, child: const Text('Daftar')),
        ]),
      ),
    );
  }
}
```

### `lib/screens/form_pendaftaran_page.dart`

```dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class FormPendaftaranPage extends StatefulWidget {
  const FormPendaftaranPage({super.key});

  @override
  State<FormPendaftaranPage> createState() => _FormPendaftaranPageState();
}

class _FormPendaftaranPageState extends State<FormPendaftaranPage> {
  final _key = GlobalKey<FormState>();
  final nama = TextEditingController();
  final nik = TextEditingController();
  final alamat = TextEditingController();
  final hp = TextEditingController();
  List<dynamic> riwayat = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final d = await ApiService.pendaftaranSaya();
    setState(() => riwayat = d);
  }

  Future<void> _kirim() async {
    if (!_key.currentState!.validate()) return;
    final ok = await ApiService.kirimPendaftaran({
      'nama_lengkap': nama.text,
      'nik': nik.text,
      'alamat': alamat.text,
      'no_hp': hp.text,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Pendaftaran terkirim' : 'Gagal mengirim')));
    if (ok) _muat();
  }

  String? _wajib(String? v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Formulir Pendaftaran')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Form(
          key: _key,
          child: Column(children: [
            TextFormField(
                controller: nama,
                validator: _wajib,
                decoration: const InputDecoration(labelText: 'Nama Lengkap')),
            TextFormField(
                controller: nik,
                validator: _wajib,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'NIK')),
            TextFormField(
                controller: alamat,
                validator: _wajib,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Alamat')),
            TextFormField(
                controller: hp,
                validator: _wajib,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'No. HP')),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _kirim, child: const Text('Kirim Pendaftaran')),
          ]),
        ),
        const Divider(height: 32),
        const Text('Riwayat Pendaftaran',
            style: TextStyle(fontWeight: FontWeight.bold)),
        ...riwayat.map((r) => ListTile(
              title: Text(r['nama_lengkap'] ?? ''),
              trailing: Chip(label: Text(r['status'])),
            )),
      ]),
    );
  }
}
```

### `lib/screens/admin_page.dart`

```dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  List<dynamic> data = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final d = await ApiService.semuaPendaftaran();
    setState(() => data = d);
  }

  Future<void> _ubah(int id, String status) async {
    await ApiService.ubahStatus(id, status);
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin - Data Pendaftar')),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: ListView.builder(
          itemCount: data.length,
          itemBuilder: (_, i) {
            final d = data[i];
            return Card(
              child: ListTile(
                title: Text(d['nama_lengkap'] ?? ''),
                subtitle: Text('NIK: ${d['nik']}\nStatus: ${d['status']}'),
                isThreeLine: true,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () => _ubah(d['id'], 'diterima')),
                  IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () => _ubah(d['id'], 'ditolak')),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}
```

---

## 6. Izin Internet di Android

Edit `android/app/src/main/AndroidManifest.xml`.

Tambahkan sebelum tag `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Di dalam tag `<application ...>` tambahkan:

```xml
android:usesCleartextTraffic="true"
```

Ini agar aplikasi bisa memakai `http://` saat pengembangan. Untuk produksi, gunakan HTTPS.

---

## 7. Menjalankan Aplikasi

1. Jalankan MySQL dan import skema database.
2. Jalankan backend: `node server.js`.
3. Jalankan aplikasi di emulator: `flutter run`.
4. Jika memakai HP asli, ganti `baseUrl` di `api_service.dart` ke IP laptop (HP dan laptop harus satu jaringan Wi-Fi), misalnya `http://192.168.1.5:3000`.

---

## 8. Build APK

```bash
flutter build apk --release
```

Hasil: `build/app/outputs/flutter-apk/app-release.apk`

---

## 9. Catatan Penting

- Untuk penggunaan nyata, backend harus di-hosting (VPS, Railway, dll.) dan memakai **HTTPS**, lalu `baseUrl` diganti ke domain tersebut.
- Simpan `SECRET` JWT dan kredensial database di file `.env`, jangan ditulis langsung di kode.
- Jangan membuat akun admin dari aplikasi publik; ubah role lewat database seperti di langkah 4.
- Tambahkan validasi di sisi server (panjang NIK, format email, dll.), bukan hanya di Flutter.

---

## 10. Pengembangan Lanjutan (Opsional)

- Upload dokumen atau foto (KTP, ijazah) memakai `multer` di backend dan `image_picker` di Flutter.
- Notifikasi status pendaftaran.
- Pencarian dan filter data pendaftar di halaman admin.
- Fitur logout dan penyimpanan sesi login agar tidak perlu login ulang.
