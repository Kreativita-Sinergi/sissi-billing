-- ── Server mati (mati lampu, PC server dimatikan, Windows restart) ────────
-- Server menulis detak ke server_heartbeat tiap 20 detik. Saat menyala lagi
-- dan detak terakhir sudah lebih dari 2 menit lalu, server menganggap dirinya
-- sempat mati: setiap sesi yang sedang berjalan dijeda otomatis TERHITUNG
-- SEJAK detak terakhir (jeda biasa di session_pauses), lalu dicatat di
-- server_outages. Kasir kemudian memilih:
--   compensated : jeda dilanjutkan → waktu selama server mati tidak dihitung
--                 (paket tidak terpotong, argo tidak bertambah);
--   charged     : jeda dihapus → waktu server mati tetap dihitung, seperti
--                 tidak pernah dijeda.

-- Satu baris global (bukan milik rental). beat_at NULL = belum pernah berdetak.
CREATE TABLE IF NOT EXISTS server_heartbeat (
    id      BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
    beat_at TIMESTAMPTZ
);
INSERT INTO server_heartbeat (id) VALUES (TRUE) ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS server_outages (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    started_at  TIMESTAMPTZ NOT NULL, -- detak terakhir sebelum mati
    ended_at    TIMESTAMPTZ NOT NULL, -- server menyala lagi
    status      TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'compensated', 'charged')),
    resolved_by TEXT NOT NULL DEFAULT '',
    resolved_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS server_outages_pending_idx ON server_outages (tenant_id) WHERE status = 'pending';

-- Sesi yang dijeda otomatis oleh satu kejadian server mati.
CREATE TABLE IF NOT EXISTS server_outage_sessions (
    outage_id  UUID NOT NULL REFERENCES server_outages (id) ON DELETE CASCADE,
    session_id UUID NOT NULL REFERENCES sessions (id) ON DELETE CASCADE,
    tenant_id  UUID NOT NULL REFERENCES tenants (id) ON DELETE CASCADE,
    PRIMARY KEY (outage_id, session_id)
);
