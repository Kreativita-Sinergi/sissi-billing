-- ── Hari & jam berlaku paket ─────────────────────────────────────────────
-- Batas kapan paket boleh DIMULAI (mis. paket pagi Senin–Jumat 08.30–11.30);
-- mainnya boleh melewati jam itu. available_days kosong = selalu berlaku,
-- available_start = available_end = 0 berarti sepanjang hari,
-- available_end < available_start = melewati tengah malam.
ALTER TABLE packages
    ADD COLUMN IF NOT EXISTS available_days  INT[] NOT NULL DEFAULT '{}',
    ADD COLUMN IF NOT EXISTS available_start INT   NOT NULL DEFAULT 0 CHECK (available_start BETWEEN 0 AND 1439),
    ADD COLUMN IF NOT EXISTS available_end   INT   NOT NULL DEFAULT 0 CHECK (available_end BETWEEN 0 AND 1439);
