-- ── Kontrol TV eksternal ─────────────────────────────────────────────────
-- Dipakai bila aplikasi Sissi berjalan di STB / TV box, sehingga input HDMI
-- PlayStation ada di TV dan tidak bisa dibuka lewat Android di STB.
-- Isinya entity.TvControl; '{}' = cara lama (TV Android membuka input sendiri).
ALTER TABLE devices ADD COLUMN IF NOT EXISTS tv_control JSONB NOT NULL DEFAULT '{}';
