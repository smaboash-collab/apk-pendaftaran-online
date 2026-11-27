require('dotenv').config();

const bcrypt = require('bcryptjs');
const cors = require('cors');
const express = require('express');
const jwt = require('jsonwebtoken');
const multer = require('multer');
const crypto = require('node:crypto');
const fs = require('node:fs/promises');
const mysql = require('mysql2/promise');
const path = require('node:path');

const app = express();
const port = Number(process.env.PORT || 3000);
const secret = process.env.JWT_SECRET;
const uploadDirectory = path.join(__dirname, 'uploads');
const uploadLimit = 5 * 1024 * 1024;
const agamaList = [
  'Islam',
  'Kristen Protestan',
  'Katolik',
  'Hindu',
  'Buddha',
  'Konghucu',
  'Lainnya',
];
const documentFields = [
  { name: 'kartu_keluarga', label: 'Kartu Keluarga' },
  { name: 'ijazah', label: 'Ijazah' },
  { name: 'foto', label: 'Pas foto' },
];

if (!secret || secret.length < 32) {
  throw new Error('JWT_SECRET wajib diatur dan memiliki minimal 32 karakter.');
}

const db = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'pendaftaran',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

const receiveDocuments = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: uploadLimit,
    files: documentFields.length,
    fields: 24,
    parts: 30,
  },
  fileFilter: (_req, file, callback) => {
    const extension = path.extname(file.originalname).toLowerCase();
    const allowed = file.fieldname === 'foto'
      ? ['.jpg', '.jpeg', '.png'].includes(extension)
      : ['.jpg', '.jpeg', '.png', '.pdf'].includes(extension);
    if (!allowed) {
      return callback(new Error(
        file.fieldname === 'foto'
          ? 'Pas foto harus berupa JPG atau PNG.'
          : 'Kartu Keluarga dan ijazah harus berupa PDF, JPG, atau PNG.',
      ));
    }
    return callback(null, true);
  },
}).fields(documentFields.map(({ name }) => ({ name, maxCount: 1 })));

app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
app.use(express.json({ limit: '32kb' }));
app.use((req, _res, next) => {
  if (!req.body || typeof req.body !== 'object' || Array.isArray(req.body)) {
    req.body = {};
  }
  next();
});

function asyncRoute(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

function auth(requiredRole) {
  return (req, res, next) => {
    const authorization = req.headers.authorization || '';
    const [scheme, token] = authorization.split(' ');
    if (scheme !== 'Bearer' || !token) {
      return res.status(401).json({ pesan: 'Silakan login terlebih dahulu.' });
    }

    try {
      const user = jwt.verify(token, secret);
      if (requiredRole && user.role !== requiredRole) {
        return res.status(403).json({ pesan: 'Akses ditolak.' });
      }
      req.user = user;
      return next();
    } catch (error) {
      if (error instanceof jwt.JsonWebTokenError || error instanceof jwt.TokenExpiredError) {
        return res.status(401).json({ pesan: 'Token tidak valid atau kedaluwarsa.' });
      }
      return next(error);
    }
  };
}

function cleanString(value) {
  return typeof value === 'string' ? value.trim() : '';
}

function validateDate(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const parsed = new Date(`${value}T00:00:00.000Z`);
  return !Number.isNaN(parsed.getTime())
    && parsed.toISOString().slice(0, 10) === value
    && value <= new Date().toISOString().slice(0, 10);
}

function inspectDocument(file, fieldName) {
  const bytes = file.buffer;
  let detected;
  if (bytes.subarray(0, 5).toString('ascii') === '%PDF-') {
    detected = { extension: 'pdf', mime: 'application/pdf' };
  } else if (bytes.length >= 3
    && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    detected = { extension: 'jpg', mime: 'image/jpeg' };
  } else if (
    bytes.length >= 8
    && bytes.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
  ) {
    detected = { extension: 'png', mime: 'image/png' };
  }

  if (!detected || (fieldName === 'foto' && detected.extension === 'pdf')) {
    throw new Error(
      fieldName === 'foto'
        ? 'Isi berkas pas foto harus berupa gambar JPG atau PNG.'
        : 'Isi berkas harus berupa PDF, JPG, atau PNG.',
    );
  }
  return detected;
}

function applicationFields(body) {
  const fields = {
    nama: cleanString(body.nama_lengkap),
    nik: cleanString(body.nik),
    alamat: cleanString(body.alamat),
    noHp: cleanString(body.no_hp),
    tempatLahir: cleanString(body.tempat_lahir),
    tanggalLahir: cleanString(body.tanggal_lahir),
    agama: cleanString(body.agama),
    anakKe: cleanString(body.anak_ke),
    jumlahSaudara: cleanString(body.jumlah_saudara),
    asalSekolah: cleanString(body.asal_sekolah),
    alamatSekolah: cleanString(body.alamat_sekolah_asal),
    namaAyah: cleanString(body.nama_ayah),
    namaIbu: cleanString(body.nama_ibu),
    pekerjaanAyah: cleanString(body.pekerjaan_ayah),
    pekerjaanIbu: cleanString(body.pekerjaan_ibu),
    penghasilanAyah: cleanString(body.penghasilan_ayah),
    penghasilanIbu: cleanString(body.penghasilan_ibu),
  };
  const requiredText = [
    ['nama_lengkap', fields.nama, 100],
    ['alamat', fields.alamat, 5000],
    ['tempat_lahir', fields.tempatLahir, 100],
    ['asal_sekolah', fields.asalSekolah, 150],
    ['alamat_sekolah_asal', fields.alamatSekolah, 5000],
    ['nama_ayah', fields.namaAyah, 100],
    ['nama_ibu', fields.namaIbu, 100],
    ['pekerjaan_ayah', fields.pekerjaanAyah, 100],
    ['pekerjaan_ibu', fields.pekerjaanIbu, 100],
    ['penghasilan_ayah', fields.penghasilanAyah, 100],
    ['penghasilan_ibu', fields.penghasilanIbu, 100],
  ];
  for (const [label, value, maxLength] of requiredText) {
    if (!value || value.length > maxLength) {
      return { error: `${label} wajib diisi (maksimal ${maxLength} karakter).` };
    }
  }
  if (!/^\d{16}$/.test(fields.nik)) {
    return { error: 'NIK harus terdiri dari 16 angka.' };
  }
  if (!/^[0-9+]{8,15}$/.test(fields.noHp.replace(/\s/g, ''))) {
    return { error: 'Nomor HP tidak valid.' };
  }
  if (!validateDate(fields.tanggalLahir)) {
    return { error: 'Tanggal lahir tidak valid atau berada di masa depan.' };
  }
  if (!agamaList.includes(fields.agama)) {
    return { error: 'Silakan pilih agama yang tersedia.' };
  }
  if (!/^\d{1,2}$/.test(fields.anakKe) || !/^\d{1,2}$/.test(fields.jumlahSaudara)) {
    return { error: 'Urutan anak dan jumlah saudara wajib diisi.' };
  }
  fields.anakKe = Number(fields.anakKe);
  fields.jumlahSaudara = Number(fields.jumlahSaudara);
  if (
    fields.jumlahSaudara < 1
    || fields.jumlahSaudara > 30
    || fields.anakKe < 1
    || fields.anakKe > fields.jumlahSaudara
  ) {
    return { error: 'Urutan anak harus 1 sampai jumlah total bersaudara (maksimal 30).' };
  }
  return { fields };
}

function getDocuments(req) {
  return documentFields.map(({ name }) => {
    const file = req.files?.[name]?.[0];
    if (!file) throw new Error(`Berkas ${name.replaceAll('_', ' ')} wajib diunggah.`);
    const detected = inspectDocument(file, name);
    const safeOriginalName = path.basename(file.originalname).slice(0, 255);
    return {
      field: name,
      file,
      detected,
      originalName: safeOriginalName,
      storedName: `${crypto.randomUUID()}.${detected.extension}`,
    };
  });
}

app.post('/register', asyncRoute(async (req, res) => {
  const nama = cleanString(req.body.nama);
  const email = cleanString(req.body.email).toLowerCase();
  const password = req.body.password;

  if (nama.length < 2 || nama.length > 100) {
    return res.status(400).json({ pesan: 'Nama harus terdiri dari 2 sampai 100 karakter.' });
  }
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 100) {
    return res.status(400).json({ pesan: 'Format email tidak valid.' });
  }
  if (typeof password !== 'string' || password.length < 8 || password.length > 72) {
    return res.status(400).json({ pesan: 'Password harus terdiri dari 8 sampai 72 karakter.' });
  }

  const hash = await bcrypt.hash(password, 10);
  try {
    await db.execute(
      'INSERT INTO users (nama, email, password) VALUES (?, ?, ?)',
      [nama, email, hash],
    );
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ pesan: 'Email sudah terdaftar.' });
    }
    throw error;
  }
  return res.status(201).json({ pesan: 'Registrasi berhasil.' });
}));

app.post('/login', asyncRoute(async (req, res) => {
  const email = cleanString(req.body.email).toLowerCase();
  const password = req.body.password;
  if (!email || typeof password !== 'string') {
    return res.status(400).json({ pesan: 'Email dan password wajib diisi.' });
  }

  const [rows] = await db.execute(
    'SELECT id, nama, email, password, role FROM users WHERE email = ? LIMIT 1',
    [email],
  );
  if (!rows.length || !(await bcrypt.compare(password, rows[0].password))) {
    return res.status(401).json({ pesan: 'Email atau password salah.' });
  }

  const user = rows[0];
  const token = jwt.sign(
    { id: user.id, role: user.role },
    secret,
    { expiresIn: '7d' },
  );
  return res.json({ token, role: user.role, nama: user.nama });
}));

app.post('/pendaftaran', auth('user'), receiveDocuments, asyncRoute(async (req, res) => {
  const validation = applicationFields(req.body);
  if (validation.error) return res.status(400).json({ pesan: validation.error });

  let documents;
  try {
    documents = getDocuments(req);
  } catch (error) {
    return res.status(400).json({ pesan: error.message });
  }

  const fields = validation.fields;
  const connection = await db.getConnection();
  const writtenFiles = [];
  try {
    await connection.beginTransaction();
    const [result] = await connection.execute(
      `INSERT INTO pendaftaran (
        user_id, nama_lengkap, nik, alamat, no_hp, tempat_lahir, tanggal_lahir,
        agama, anak_ke, jumlah_saudara, asal_sekolah, alamat_sekolah_asal,
        nama_ayah, nama_ibu, pekerjaan_ayah, pekerjaan_ibu,
        penghasilan_ayah, penghasilan_ibu
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        req.user.id, fields.nama, fields.nik, fields.alamat, fields.noHp,
        fields.tempatLahir, fields.tanggalLahir, fields.agama, fields.anakKe,
        fields.jumlahSaudara, fields.asalSekolah, fields.alamatSekolah,
        fields.namaAyah, fields.namaIbu, fields.pekerjaanAyah, fields.pekerjaanIbu,
        fields.penghasilanAyah, fields.penghasilanIbu,
      ],
    );

    await fs.mkdir(uploadDirectory, { recursive: true });
    for (const document of documents) {
      const fullPath = path.join(uploadDirectory, document.storedName);
      await fs.writeFile(fullPath, document.file.buffer, { flag: 'wx' });
      writtenFiles.push(fullPath);
      await connection.execute(
        `INSERT INTO pendaftaran_berkas
          (pendaftaran_id, jenis, nama_asli, nama_tersimpan, tipe_mime, ukuran)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [
          result.insertId, document.field, document.originalName,
          document.storedName, document.detected.mime, document.file.size,
        ],
      );
    }
    await connection.commit();
    return res.status(201).json({ pesan: 'Pendaftaran dan berkas berhasil dikirim.' });
  } catch (error) {
    await connection.rollback();
    const cleanup = await Promise.allSettled(
      writtenFiles.map((filePath) => fs.unlink(filePath)),
    );
    for (const result of cleanup) {
      if (result.status === 'rejected') console.error('Gagal membersihkan berkas unggahan:', result.reason);
    }
    throw error;
  } finally {
    connection.release();
  }
}));

app.get('/pendaftaran/saya', auth('user'), asyncRoute(async (req, res) => {
  const [rows] = await db.execute(
    `SELECT p.id, p.nama_lengkap, p.nik, p.alamat, p.no_hp,
            p.tempat_lahir, p.tanggal_lahir, p.agama, p.anak_ke,
            p.jumlah_saudara, p.asal_sekolah, p.alamat_sekolah_asal,
            p.nama_ayah, p.nama_ibu, p.pekerjaan_ayah, p.pekerjaan_ibu,
            p.penghasilan_ayah, p.penghasilan_ibu, p.status, p.created_at,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'kartu_keluarga') AS has_kartu_keluarga,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'ijazah') AS has_ijazah,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'foto') AS has_foto
     FROM pendaftaran p WHERE p.user_id = ? ORDER BY p.created_at DESC`,
    [req.user.id],
  );
  return res.json(rows);
}));

app.get('/admin/pendaftaran', auth('admin'), asyncRoute(async (_req, res) => {
  const [rows] = await db.execute(
    `SELECT p.id, p.user_id, u.nama AS nama_akun, u.email,
            p.nama_lengkap, p.nik, p.alamat, p.no_hp, p.tempat_lahir,
            p.tanggal_lahir, p.agama, p.anak_ke, p.jumlah_saudara,
            p.asal_sekolah, p.alamat_sekolah_asal, p.nama_ayah, p.nama_ibu,
            p.pekerjaan_ayah, p.pekerjaan_ibu, p.penghasilan_ayah,
            p.penghasilan_ibu, p.status, p.created_at,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'kartu_keluarga') AS has_kartu_keluarga,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'ijazah') AS has_ijazah,
            EXISTS(SELECT 1 FROM pendaftaran_berkas b
                   WHERE b.pendaftaran_id = p.id AND b.jenis = 'foto') AS has_foto,
            (SELECT b.tipe_mime FROM pendaftaran_berkas b
             WHERE b.pendaftaran_id = p.id AND b.jenis = 'kartu_keluarga' LIMIT 1) AS kartu_keluarga_mime,
            (SELECT b.tipe_mime FROM pendaftaran_berkas b
             WHERE b.pendaftaran_id = p.id AND b.jenis = 'ijazah' LIMIT 1) AS ijazah_mime,
            (SELECT b.tipe_mime FROM pendaftaran_berkas b
             WHERE b.pendaftaran_id = p.id AND b.jenis = 'foto' LIMIT 1) AS foto_mime
     FROM pendaftaran p
     JOIN users u ON u.id = p.user_id
     ORDER BY p.created_at DESC`,
  );
  return res.json(rows);
}));

app.get('/admin/pendaftaran/:id/berkas/:jenis', auth('admin'), asyncRoute(async (req, res, next) => {
  const id = Number(req.params.id);
  const allowedTypes = documentFields.map(({ name }) => name);
  if (!Number.isSafeInteger(id) || id < 1 || !allowedTypes.includes(req.params.jenis)) {
    return res.status(400).json({ pesan: 'Pendaftaran atau jenis berkas tidak valid.' });
  }
  const [rows] = await db.execute(
    `SELECT nama_asli, nama_tersimpan, tipe_mime FROM pendaftaran_berkas
     WHERE pendaftaran_id = ? AND jenis = ? LIMIT 1`,
    [id, req.params.jenis],
  );
  if (!rows.length) return res.status(404).json({ pesan: 'Berkas tidak ditemukan.' });

  const storedName = rows[0].nama_tersimpan;
  if (!/^[0-9a-f-]{36}\.(pdf|jpg|png)$/.test(storedName)) {
    throw new Error('Nama berkas tersimpan tidak valid.');
  }
  res.type(rows[0].tipe_mime);
  return res.download(
    path.join(uploadDirectory, storedName),
    rows[0].nama_asli,
    (error) => {
      if (error && !res.headersSent) next(error);
    },
  );
}));

app.put('/admin/pendaftaran/:id', auth('admin'), asyncRoute(async (req, res) => {
  const id = Number(req.params.id);
  const status = req.body.status;
  if (!Number.isSafeInteger(id) || id < 1) {
    return res.status(400).json({ pesan: 'ID pendaftaran tidak valid.' });
  }
  if (status !== 'diterima' && status !== 'ditolak') {
    return res.status(400).json({ pesan: 'Status hanya boleh diterima atau ditolak.' });
  }

  const [result] = await db.execute(
    'UPDATE pendaftaran SET status = ? WHERE id = ?',
    [status, id],
  );
  if (result.affectedRows === 0) {
    return res.status(404).json({ pesan: 'Pendaftaran tidak ditemukan.' });
  }
  return res.json({ pesan: 'Status pendaftaran diperbarui.' });
}));

app.use((error, _req, res, _next) => {
  console.error(error);
  if (error instanceof multer.MulterError) {
    return res.status(400).json({
      pesan: error.code === 'LIMIT_FILE_SIZE'
        ? 'Ukuran setiap berkas maksimal 5 MB.'
        : 'Berkas unggahan tidak valid atau melebihi batas.',
    });
  }
  if (error.message?.includes('harus berupa')) {
    return res.status(400).json({ pesan: error.message });
  }
  if (error instanceof SyntaxError && error.status === 400 && 'body' in error) {
    return res.status(400).json({ pesan: 'Format JSON tidak valid.' });
  }
  if (error.code === 'ENOENT') {
    return res.status(404).json({ pesan: 'Berkas tidak ditemukan di server.' });
  }
  return res.status(500).json({ pesan: 'Terjadi kesalahan pada server.' });
});

async function start() {
  await db.query('SELECT 1');
  app.listen(port, () => {
    console.log(`API pendaftaran berjalan di port ${port}.`);
  });
}

start().catch((error) => {
  console.error('Gagal menghubungkan API ke database:', error);
  process.exitCode = 1;
});
