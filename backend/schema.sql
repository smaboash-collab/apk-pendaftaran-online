CREATE DATABASE IF NOT EXISTS pendaftaran
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE pendaftaran;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nama VARCHAR(100) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  role ENUM('user', 'admin') NOT NULL DEFAULT 'user',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pendaftaran (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  nama_lengkap VARCHAR(100) NOT NULL,
  nik CHAR(16) NOT NULL,
  alamat TEXT NOT NULL,
  no_hp VARCHAR(20) NOT NULL,
  tempat_lahir VARCHAR(100) NULL,
  tanggal_lahir DATE NULL,
  agama VARCHAR(30) NULL,
  anak_ke SMALLINT UNSIGNED NULL,
  jumlah_saudara SMALLINT UNSIGNED NULL,
  asal_sekolah VARCHAR(150) NULL,
  alamat_sekolah_asal TEXT NULL,
  nama_ayah VARCHAR(100) NULL,
  nama_ibu VARCHAR(100) NULL,
  pekerjaan_ayah VARCHAR(100) NULL,
  pekerjaan_ibu VARCHAR(100) NULL,
  penghasilan_ayah VARCHAR(100) NULL,
  penghasilan_ibu VARCHAR(100) NULL,
  status ENUM('menunggu', 'diterima', 'ditolak') NOT NULL DEFAULT 'menunggu',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_pendaftaran_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE,
  INDEX idx_pendaftaran_user_created (user_id, created_at),
  INDEX idx_pendaftaran_created (created_at)
);

CREATE TABLE IF NOT EXISTS pendaftaran_berkas (
  id INT AUTO_INCREMENT PRIMARY KEY,
  pendaftaran_id INT NOT NULL,
  jenis ENUM('kartu_keluarga', 'ijazah', 'foto') NOT NULL,
  nama_asli VARCHAR(255) NOT NULL,
  nama_tersimpan VARCHAR(80) NOT NULL UNIQUE,
  tipe_mime VARCHAR(50) NOT NULL,
  ukuran INT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_berkas_pendaftaran
    FOREIGN KEY (pendaftaran_id) REFERENCES pendaftaran(id)
    ON DELETE CASCADE,
  UNIQUE KEY uq_pendaftaran_jenis_berkas (pendaftaran_id, jenis),
  INDEX idx_berkas_nama_tersimpan (nama_tersimpan)
);
