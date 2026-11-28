-- Migrasi: kolom pembayaran + pengiriman untuk pesanan online.
-- Jalankan: psql -U postgres -d sistem_stok_toko -f database/migration_order_payment.sql

BEGIN;

ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS payment_method    VARCHAR(30),
  ADD COLUMN IF NOT EXISTS payment_proof_url TEXT,
  ADD COLUMN IF NOT EXISTS payment_status    VARCHAR(20) NOT NULL DEFAULT 'belum_bayar',
  ADD COLUMN IF NOT EXISTS paid_at           TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS shipping_address  TEXT,
  ADD COLUMN IF NOT EXISTS phone             VARCHAR(30),
  ADD COLUMN IF NOT EXISTS shipping_cost     NUMERIC(14,2) NOT NULL DEFAULT 0;

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_payment_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_payment_status_check
  CHECK (payment_status IN ('belum_bayar', 'menunggu_verifikasi', 'lunas'));

ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_shipping_cost_nonnegative;
ALTER TABLE orders ADD CONSTRAINT orders_shipping_cost_nonnegative
  CHECK (shipping_cost >= 0);

CREATE INDEX IF NOT EXISTS idx_orders_payment_status ON orders (payment_status);

COMMIT;
