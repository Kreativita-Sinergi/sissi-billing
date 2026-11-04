-- ── Billing PC warnet ─────────────────────────────────────────────────────
-- Satu rental bisa punya stasiun PlayStation (TV + konsol) dan PC warnet
-- sekaligus. Billing, paket, tarif, F&B, member, shift, dan laporan dipakai
-- bersama; yang berbeda hanya jenis stasiun dan aplikasi klien di perangkatnya.
--
-- stations.kind : 'console' (PlayStation + Android TV) · 'pc' (PC warnet).
-- devices.kind  : 'tv' (aplikasi Android TV) · 'pc' (aplikasi klien Windows).
-- devices.specs : spesifikasi yang dilaporkan PC sendiri
--                 ({hostname, os, cpu, ram_gb, gpu, mac}).
--
-- Bawaan 'console' / 'tv' supaya data & APK TV yang sudah terpasang tidak
-- berubah apa-apa.

ALTER TABLE stations ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'console';
ALTER TABLE stations DROP CONSTRAINT IF EXISTS stations_kind_check;
ALTER TABLE stations ADD CONSTRAINT stations_kind_check CHECK (kind IN ('console', 'pc'));

ALTER TABLE devices ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'tv';
ALTER TABLE devices DROP CONSTRAINT IF EXISTS devices_kind_check;
ALTER TABLE devices ADD CONSTRAINT devices_kind_check CHECK (kind IN ('tv', 'pc'));
ALTER TABLE devices ADD COLUMN IF NOT EXISTS specs JSONB NOT NULL DEFAULT '{}';

-- Berapa lama PC boleh tetap terbuka saat tidak tersambung ke server untuk
-- sesi argo (paket tetap terkunci tepat saat jatahnya habis).
ALTER TABLE settings ADD COLUMN IF NOT EXISTS pc_offline_grace_minutes INT NOT NULL DEFAULT 10
    CHECK (pc_offline_grace_minutes BETWEEN 0 AND 240);
