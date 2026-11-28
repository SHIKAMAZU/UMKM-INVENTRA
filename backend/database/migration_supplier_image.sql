-- Migrasi: tambah kolom gambar supplier tanpa menghapus data lama.
-- Jalankan: psql -U postgres -d sistem_stok_toko -f database/migration_supplier_image.sql

BEGIN;

ALTER TABLE suppliers ADD COLUMN IF NOT EXISTS image_url TEXT;

COMMIT;
