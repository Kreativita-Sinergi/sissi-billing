-- ── Mode usaha, akses kasir per jenis stasiun, saldo waktu member ──────────
--
-- settings.enable_console / enable_pc : pemilik menyalakan billing PlayStation,
--     PC warnet, atau keduanya. Jenis yang mati disembunyikan dari kasir dan
--     tidak bisa memulai sesi baru (data lamanya tetap ada).
--
-- users.station_scope : stasiun yang boleh diatur akun kasir:
--     'all' (PS & PC) · 'console' (PlayStation saja) · 'pc' (PC warnet saja).
--     Pemilik selalu boleh semuanya.
--
-- members.time_minutes : sisa waktu main yang sudah dibeli member. Dipakai
--     untuk memulai sesi (billing_mode 'package' dengan member_minutes > 0);
--     sisa yang belum terpakai saat sesi dihentikan dikembalikan ke member.
-- member_time_ledger   : mutasi saldo waktu (beli, pakai, kembali, koreksi,
--     batal).

ALTER TABLE settings
    ADD COLUMN IF NOT EXISTS enable_console BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS enable_pc      BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE users ADD COLUMN IF NOT EXISTS station_scope TEXT NOT NULL DEFAULT 'all';
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_station_scope_check;
ALTER TABLE users ADD CONSTRAINT users_station_scope_check CHECK (station_scope IN ('all', 'console', 'pc'));

ALTER TABLE members
    ADD COLUMN IF NOT EXISTS time_minutes INT NOT NULL DEFAULT 0 CHECK (time_minutes >= 0);

ALTER TABLE sessions
    ADD COLUMN IF NOT EXISTS member_minutes          INT NOT NULL DEFAULT 0 CHECK (member_minutes >= 0),
    ADD COLUMN IF NOT EXISTS member_minutes_returned INT NOT NULL DEFAULT 0 CHECK (member_minutes_returned >= 0);

-- Pembelian waktu member tercatat sebagai transaksi biasa (masuk laporan &
-- shift); kolom ini dipakai untuk menarik kembali waktunya bila dibatalkan.
ALTER TABLE transactions
    ADD COLUMN IF NOT EXISTS member_time_minutes INT NOT NULL DEFAULT 0 CHECK (member_time_minutes >= 0);

CREATE TABLE IF NOT EXISTS member_time_ledger (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id      UUID NOT NULL REFERENCES tenants (id),
    member_id      UUID NOT NULL,
    kind           TEXT NOT NULL CHECK (kind IN ('buy', 'use', 'return', 'adjust', 'void')),
    delta_minutes  INT  NOT NULL,
    balance_after  INT  NOT NULL CHECK (balance_after >= 0),
    transaction_id UUID,
    session_id     UUID,
    note           TEXT NOT NULL DEFAULT '',
    user_name      TEXT NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id),
    FOREIGN KEY (tenant_id, transaction_id) REFERENCES transactions (tenant_id, id),
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id)
);
CREATE INDEX IF NOT EXISTS member_time_ledger_member_idx
    ON member_time_ledger (tenant_id, member_id, created_at DESC);

DROP TRIGGER IF EXISTS member_time_ledger_sync ON member_time_ledger;
CREATE TRIGGER member_time_ledger_sync AFTER INSERT OR UPDATE OR DELETE ON member_time_ledger
    FOR EACH ROW EXECUTE FUNCTION sync_capture();
