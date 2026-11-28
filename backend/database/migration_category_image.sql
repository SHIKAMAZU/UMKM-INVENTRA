-- Migrasi: tambah kolom gambar kategori tanpa menghapus data lama.
-- Jalankan: psql -U postgres -d sistem_stok_toko -f database/migration_category_image.sql

BEGIN;

ALTER TABLE categories ADD COLUMN IF NOT EXISTS image_url TEXT;

COMMIT;
