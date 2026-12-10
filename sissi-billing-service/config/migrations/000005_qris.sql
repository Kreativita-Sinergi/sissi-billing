-- ── QRIS pembayaran ───────────────────────────────────────────────────────
-- Gambar QRIS statis rental (data URL PNG/JPEG/WebP, ≤ 1 MB), ditampilkan
-- kasir saat pelanggan membayar dengan QRIS. Kosong = belum di-upload.
ALTER TABLE settings ADD COLUMN IF NOT EXISTS qris_image TEXT NOT NULL DEFAULT '';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS qris_updated_at TIMESTAMPTZ;
