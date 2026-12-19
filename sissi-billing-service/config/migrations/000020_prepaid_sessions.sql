-- ── Bayar di muka (paket) ────────────────────────────────────────────────
-- prepaid: sesi dibayar saat dimulai. Begitu waktunya habis (atau distop)
-- dan tidak ada kekurangan, sesi langsung selesai tanpa ke kasir lagi.
-- rental_paid: bagian sewa yang sudah dibayar lewat transaksi; sisanya
-- (tambah waktu yang belum dibayar) ditagih saat bayar berikutnya.
ALTER TABLE sessions ADD COLUMN IF NOT EXISTS prepaid     BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE sessions ADD COLUMN IF NOT EXISTS rental_paid BIGINT  NOT NULL DEFAULT 0 CHECK (rental_paid >= 0);

-- prepay_packages: tombol paket cepat & dialog mulai di kasir langsung meminta
-- pembayaran dulu (pengaturan tampilan kasir; server menerima keduanya).
ALTER TABLE settings ADD COLUMN IF NOT EXISTS prepay_packages BOOLEAN NOT NULL DEFAULT FALSE;

-- Pesanan F&B yang sudah masuk transaksi (dibayar di muka / bayar sebagian).
-- NULL = belum dibayar, ikut ditagih saat bayar berikutnya.
ALTER TABLE session_orders ADD COLUMN IF NOT EXISTS transaction_id UUID REFERENCES transactions (id);
