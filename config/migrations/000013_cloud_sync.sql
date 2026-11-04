-- ── Sinkron hybrid: server lokal → cloud ──────────────────────────────────
-- Server di rental (lokal) tetap jalan tanpa internet dan menjadi sumber
-- kebenaran. Setiap perubahan data rental dicatat trigger ke sync_outbox,
-- lalu dikirim worker ke server cloud (mis. apibilling.sissi.id) begitu
-- internet ada. Di cloud, rental itu menjadi "mirror": hanya bisa dipantau
-- (dibaca), tidak bisa diubah, supaya tidak pernah ada dua versi data.
--
-- Tabel yang sama dipasang di cloud & lokal (satu kode). Trigger hanya
-- mencatat bila sync_config.enabled (hanya di server lokal yang disambungkan).

-- Sisi LOKAL: satu baris konfigurasi.
CREATE TABLE IF NOT EXISTS sync_config (
    id            BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
    enabled       BOOLEAN NOT NULL DEFAULT FALSE,
    tenant_id     UUID REFERENCES tenants (id),
    cloud_url     TEXT NOT NULL DEFAULT '',
    sync_key      TEXT NOT NULL DEFAULT '',
    last_push_at  TIMESTAMPTZ,
    last_error    TEXT NOT NULL DEFAULT '',
    last_error_at TIMESTAMPTZ,
    pushed_total  BIGINT NOT NULL DEFAULT 0,
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO sync_config (id) VALUES (TRUE) ON CONFLICT (id) DO NOTHING;

-- Antrean perubahan. op: upsert (row_data = baris lengkap) · delete ·
-- reset (hapus semua data rental di cloud sebelum snapshot penuh).
CREATE TABLE IF NOT EXISTS sync_outbox (
    seq        BIGSERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    op         TEXT NOT NULL CHECK (op IN ('upsert', 'delete', 'reset')),
    row_id     TEXT NOT NULL DEFAULT '',
    row_data   JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Sisi CLOUD: kunci sinkron per rental (hanya hash yang disimpan).
CREATE TABLE IF NOT EXISTS sync_links (
    tenant_id    UUID PRIMARY KEY REFERENCES tenants (id),
    key_hash     TEXT NOT NULL UNIQUE,
    created_by   TEXT NOT NULL DEFAULT '',
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_push_at TIMESTAMPTZ,
    last_ip      TEXT NOT NULL DEFAULT '',
    pushed_total BIGINT NOT NULL DEFAULT 0
);

-- none = rental biasa · mirror = salinan read-only dari server lokal.
ALTER TABLE tenants ADD COLUMN IF NOT EXISTS sync_mode TEXT NOT NULL DEFAULT 'none';
ALTER TABLE tenants DROP CONSTRAINT IF EXISTS tenants_sync_mode_check;
ALTER TABLE tenants ADD CONSTRAINT tenants_sync_mode_check CHECK (sync_mode IN ('none', 'mirror'));

-- Akun pengguna TIDAK disalin (username unik di seluruh server, dan setiap
-- server lokal punya admin/kasir sendiri). Di cloud, kolom yang menunjuk akun
-- (sessions.created_by, transactions.cashier_id, shifts.user_id) dikosongkan;
-- nama kasir tetap ada di kolom teksnya.

CREATE OR REPLACE FUNCTION sync_capture() RETURNS trigger AS $$
DECLARE
    cfg_tenant UUID;
    r JSONB;
BEGIN
    SELECT tenant_id INTO cfg_tenant FROM sync_config WHERE enabled;
    IF cfg_tenant IS NULL THEN
        RETURN NULL;
    END IF;
    IF TG_OP = 'DELETE' THEN
        r := to_jsonb(OLD);
    ELSE
        r := to_jsonb(NEW);
    END IF;
    IF (r ->> 'tenant_id')::uuid IS DISTINCT FROM cfg_tenant THEN
        RETURN NULL;
    END IF;
    -- Gambar QRIS (besar) tidak ikut disalin.
    r := r - 'qris_image';
    INSERT INTO sync_outbox (table_name, op, row_id, row_data)
    VALUES (TG_TABLE_NAME,
            CASE WHEN TG_OP = 'DELETE' THEN 'delete' ELSE 'upsert' END,
            COALESCE(r ->> 'id', r ->> 'tenant_id'),
            CASE WHEN TG_OP = 'DELETE' THEN NULL ELSE r END);
    RETURN NULL;
END
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['settings', 'rate_plans', 'rate_rules', 'packages', 'products', 'stations',
        'members', 'shifts', 'sessions', 'session_events', 'session_orders', 'session_pauses',
        'transactions', 'transaction_items', 'member_ledger', 'bookings']
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS %I ON %I', t || '_sync', t);
        EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON %I FOR EACH ROW EXECUTE FUNCTION sync_capture()',
            t || '_sync', t);
    END LOOP;
END
$$;
