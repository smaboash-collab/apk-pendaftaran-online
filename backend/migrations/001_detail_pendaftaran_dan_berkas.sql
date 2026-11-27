USE pendaftaran;

ALTER TABLE pendaftaran
  ADD COLUMN tempat_lahir VARCHAR(100) NULL AFTER no_hp,
  ADD COLUMN tanggal_lahir DATE NULL AFTER tempat_lahir,
  ADD COLUMN agama VARCHAR(30) NULL AFTER tanggal_lahir,
  ADD COLUMN anak_ke SMALLINT UNSIGNED NULL AFTER agama,
  ADD COLUMN jumlah_saudara SMALLINT UNSIGNED NULL AFTER anak_ke,
  ADD COLUMN asal_sekolah VARCHAR(150) NULL AFTER jumlah_saudara,
  ADD COLUMN alamat_sekolah_asal TEXT NULL AFTER asal_sekolah,
  ADD COLUMN nama_ayah VARCHAR(100) NULL AFTER alamat_sekolah_asal,
  ADD COLUMN nama_ibu VARCHAR(100) NULL AFTER nama_ayah,
  ADD COLUMN pekerjaan_ayah VARCHAR(100) NULL AFTER nama_ibu,
  ADD COLUMN pekerjaan_ibu VARCHAR(100) NULL AFTER pekerjaan_ayah,
  ADD COLUMN penghasilan_ayah VARCHAR(100) NULL AFTER pekerjaan_ibu,
  ADD COLUMN penghasilan_ibu VARCHAR(100) NULL AFTER penghasilan_ayah;

CREATE TABLE pendaftaran_berkas (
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
