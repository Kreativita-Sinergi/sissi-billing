-- ── Background layar TV ──────────────────────────────────────────────────
-- tv_background: '' = animasi bawaan, id gambar bawaan aplikasi TV
-- (service.TvBackgroundPresets, mis. 'nebula'), atau 'custom' = gambar
-- upload rental di tabel tv_backgrounds.
-- tv_background_dim: lapisan gelap (persen) di atas gambar supaya tulisan
-- layar TV tetap terbaca.
ALTER TABLE settings ADD COLUMN IF NOT EXISTS tv_background     TEXT NOT NULL DEFAULT '';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS tv_background_dim INT  NOT NULL DEFAULT 35
    CHECK (tv_background_dim BETWEEN 0 AND 80);

-- Gambar upload (≤ 1 MB) disimpan terpisah dari settings: tabel ini tidak
-- ikut sync cloud, sama seperti gambar QRIS.
CREATE TABLE IF NOT EXISTS tv_backgrounds (
    tenant_id  UUID PRIMARY KEY REFERENCES tenants (id) ON DELETE CASCADE,
    image      BYTEA NOT NULL,
    mime       TEXT NOT NULL CHECK (mime IN ('image/jpeg', 'image/png', 'image/webp')),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
