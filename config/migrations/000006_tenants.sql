-- ── Multi-tenant (SaaS) ───────────────────────────────────────────────────
-- Setiap rental PlayStation adalah satu tenant dengan data yang terpisah
-- penuh. Semua tabel milik rental mendapat kolom tenant_id; data lama
-- dipindahkan ke tenant bawaan (id tetap) supaya instalasi yang sudah jalan
-- tidak berubah apa-apa.
--
-- Kolom tenant_id sengaja TIDAK punya DEFAULT setelah migrasi ini: INSERT
-- yang lupa mengisi tenant langsung gagal, bukan diam-diam masuk tenant
-- bawaan.

CREATE TABLE IF NOT EXISTS tenants (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name          TEXT NOT NULL,
    status        TEXT NOT NULL DEFAULT 'trial' CHECK (status IN ('trial', 'active', 'suspended')),
    trial_ends_at TIMESTAMPTZ,
    phone         TEXT NOT NULL DEFAULT '',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Tenant bawaan untuk data yang sudah ada (dan untuk seeder di database baru).
INSERT INTO tenants (id, name, status, phone)
SELECT '00000000-0000-0000-0000-000000000001',
       COALESCE((SELECT NULLIF(TRIM(business_name), '') FROM settings LIMIT 1), 'Sissi Game Center'),
       'active',
       COALESCE((SELECT phone FROM settings LIMIT 1), '')
ON CONFLICT (id) DO NOTHING;

-- ── Kolom tenant_id + isi data lama ke tenant bawaan ─────────────────────
-- ADD COLUMN dengan DEFAULT konstanta tidak menulis ulang tabel (PG 11+).
ALTER TABLE users             ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE settings          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE rate_plans        ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE rate_rules        ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE packages          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE products          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE stations          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE sessions          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE session_events    ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE session_orders    ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE session_pauses    ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE transactions      ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE transaction_items ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE device_calls      ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE counters          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE members           ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE member_ledger     ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE shifts            ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);
ALTER TABLE bookings          ADD COLUMN tenant_id UUID NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001' REFERENCES tenants (id);

ALTER TABLE users             ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE settings          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE rate_plans        ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE rate_rules        ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE packages          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE products          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE stations          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE sessions          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE session_events    ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE session_orders    ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE session_pauses    ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE transactions      ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE transaction_items ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE device_calls      ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE counters          ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE members           ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE member_ledger     ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE shifts            ALTER COLUMN tenant_id DROP DEFAULT;
ALTER TABLE bookings          ALTER COLUMN tenant_id DROP DEFAULT;

-- TV: NULL = belum dipasangkan ke rental mana pun (hanya bisa diklaim dengan
-- mengetik kode pairing-nya). TV yang sedang menunggu pairing (punya kode,
-- tanpa stasiun) dibiarkan NULL; sisanya milik tenant bawaan.
ALTER TABLE devices ADD COLUMN tenant_id UUID REFERENCES tenants (id);
UPDATE devices SET tenant_id = '00000000-0000-0000-0000-000000000001'
    WHERE NOT (station_id IS NULL AND pair_code IS NOT NULL);
CREATE INDEX devices_tenant_idx ON devices (tenant_id);

-- ── Pengaturan: satu baris per tenant ────────────────────────────────────
ALTER TABLE settings DROP CONSTRAINT settings_pkey;
ALTER TABLE settings DROP COLUMN id;
ALTER TABLE settings ADD PRIMARY KEY (tenant_id);

-- ── Penomoran per tenant ─────────────────────────────────────────────────
ALTER TABLE counters DROP CONSTRAINT counters_pkey;
ALTER TABLE counters ADD PRIMARY KEY (tenant_id, key);

-- ── Keunikan per tenant ──────────────────────────────────────────────────
-- users.username tetap unik global karena dipakai untuk login.
DROP INDEX IF EXISTS stations_code_uq;
CREATE UNIQUE INDEX stations_code_uq ON stations (tenant_id, LOWER(code)) WHERE deleted_at IS NULL;
DROP INDEX IF EXISTS members_code_uq;
CREATE UNIQUE INDEX members_code_uq ON members (tenant_id, LOWER(code)) WHERE deleted_at IS NULL;
ALTER TABLE sessions DROP CONSTRAINT IF EXISTS sessions_number_key;
CREATE UNIQUE INDEX sessions_number_uq ON sessions (tenant_id, number);
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_number_key;
CREATE UNIQUE INDEX transactions_number_uq ON transactions (tenant_id, number);
-- Satu shift terbuka per rental (dulu: satu untuk seluruh database).
DROP INDEX IF EXISTS shifts_one_open_uq;
CREATE UNIQUE INDEX shifts_one_open_uq ON shifts (tenant_id) WHERE status = 'open';

-- ── Relasi antartabel wajib satu tenant ──────────────────────────────────
-- Kunci (tenant_id, id) di tabel induk + foreign key komposit di tabel anak:
-- database sendiri menolak, misalnya, sesi tenant B yang menunjuk stasiun
-- tenant A, walaupun ada bug di service. Indeks ini juga menjadi indeks
-- tenant_id untuk tabel induk.
CREATE UNIQUE INDEX users_tenant_id_uq        ON users (tenant_id, id);
CREATE UNIQUE INDEX rate_plans_tenant_id_uq   ON rate_plans (tenant_id, id);
CREATE UNIQUE INDEX packages_tenant_id_uq     ON packages (tenant_id, id);
CREATE UNIQUE INDEX products_tenant_id_uq     ON products (tenant_id, id);
CREATE UNIQUE INDEX stations_tenant_id_uq     ON stations (tenant_id, id);
CREATE UNIQUE INDEX sessions_tenant_id_uq     ON sessions (tenant_id, id);
CREATE UNIQUE INDEX transactions_tenant_id_uq ON transactions (tenant_id, id);
CREATE UNIQUE INDEX members_tenant_id_uq      ON members (tenant_id, id);
CREATE UNIQUE INDEX shifts_tenant_id_uq       ON shifts (tenant_id, id);

ALTER TABLE stations ADD CONSTRAINT stations_rate_plan_tenant_fk
    FOREIGN KEY (tenant_id, rate_plan_id) REFERENCES rate_plans (tenant_id, id);
-- TV: MATCH SIMPLE → tidak diperiksa selama tenant_id/station_id NULL.
ALTER TABLE devices ADD CONSTRAINT devices_station_tenant_fk
    FOREIGN KEY (tenant_id, station_id) REFERENCES stations (tenant_id, id);

ALTER TABLE sessions ADD CONSTRAINT sessions_station_tenant_fk
    FOREIGN KEY (tenant_id, station_id) REFERENCES stations (tenant_id, id);
ALTER TABLE sessions ADD CONSTRAINT sessions_rate_plan_tenant_fk
    FOREIGN KEY (tenant_id, rate_plan_id) REFERENCES rate_plans (tenant_id, id);
ALTER TABLE sessions ADD CONSTRAINT sessions_package_tenant_fk
    FOREIGN KEY (tenant_id, package_id) REFERENCES packages (tenant_id, id);
ALTER TABLE sessions ADD CONSTRAINT sessions_member_tenant_fk
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id);
ALTER TABLE sessions ADD CONSTRAINT sessions_created_by_tenant_fk
    FOREIGN KEY (tenant_id, created_by) REFERENCES users (tenant_id, id);

ALTER TABLE session_events ADD CONSTRAINT session_events_session_tenant_fk
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id) ON DELETE CASCADE;
ALTER TABLE session_events ADD CONSTRAINT session_events_station_tenant_fk
    FOREIGN KEY (tenant_id, station_id) REFERENCES stations (tenant_id, id);
ALTER TABLE session_orders ADD CONSTRAINT session_orders_session_tenant_fk
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id) ON DELETE CASCADE;
ALTER TABLE session_orders ADD CONSTRAINT session_orders_product_tenant_fk
    FOREIGN KEY (tenant_id, product_id) REFERENCES products (tenant_id, id);
ALTER TABLE session_pauses ADD CONSTRAINT session_pauses_session_tenant_fk
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id) ON DELETE CASCADE;

ALTER TABLE transactions ADD CONSTRAINT transactions_session_tenant_fk
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id);
ALTER TABLE transactions ADD CONSTRAINT transactions_shift_tenant_fk
    FOREIGN KEY (tenant_id, shift_id) REFERENCES shifts (tenant_id, id);
ALTER TABLE transactions ADD CONSTRAINT transactions_member_tenant_fk
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id);
ALTER TABLE transactions ADD CONSTRAINT transactions_cashier_tenant_fk
    FOREIGN KEY (tenant_id, cashier_id) REFERENCES users (tenant_id, id);
ALTER TABLE transaction_items ADD CONSTRAINT transaction_items_trx_tenant_fk
    FOREIGN KEY (tenant_id, transaction_id) REFERENCES transactions (tenant_id, id) ON DELETE CASCADE;
ALTER TABLE transaction_items ADD CONSTRAINT transaction_items_product_tenant_fk
    FOREIGN KEY (tenant_id, product_id) REFERENCES products (tenant_id, id);

-- device_calls.device_id sengaja tanpa FK komposit: TV bisa dilepas lalu
-- dipasangkan ke rental lain, sementara riwayat panggilannya tetap milik
-- rental lama.
ALTER TABLE device_calls ADD CONSTRAINT device_calls_station_tenant_fk
    FOREIGN KEY (tenant_id, station_id) REFERENCES stations (tenant_id, id);

ALTER TABLE member_ledger ADD CONSTRAINT member_ledger_member_tenant_fk
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id);
ALTER TABLE member_ledger ADD CONSTRAINT member_ledger_trx_tenant_fk
    FOREIGN KEY (tenant_id, transaction_id) REFERENCES transactions (tenant_id, id);
ALTER TABLE member_ledger ADD CONSTRAINT member_ledger_shift_tenant_fk
    FOREIGN KEY (tenant_id, shift_id) REFERENCES shifts (tenant_id, id);

ALTER TABLE rate_rules ADD CONSTRAINT rate_rules_plan_tenant_fk
    FOREIGN KEY (tenant_id, rate_plan_id) REFERENCES rate_plans (tenant_id, id) ON DELETE CASCADE;

ALTER TABLE bookings ADD CONSTRAINT bookings_station_tenant_fk
    FOREIGN KEY (tenant_id, station_id) REFERENCES stations (tenant_id, id);
ALTER TABLE bookings ADD CONSTRAINT bookings_member_tenant_fk
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id);
ALTER TABLE bookings ADD CONSTRAINT bookings_package_tenant_fk
    FOREIGN KEY (tenant_id, package_id) REFERENCES packages (tenant_id, id);
ALTER TABLE bookings ADD CONSTRAINT bookings_session_tenant_fk
    FOREIGN KEY (tenant_id, session_id) REFERENCES sessions (tenant_id, id);

ALTER TABLE shifts ADD CONSTRAINT shifts_user_tenant_fk
    FOREIGN KEY (tenant_id, user_id) REFERENCES users (tenant_id, id);

-- ── Indeks untuk query per tenant ────────────────────────────────────────
CREATE INDEX sessions_tenant_started_idx      ON sessions (tenant_id, started_at);
CREATE INDEX sessions_tenant_active_idx       ON sessions (tenant_id) WHERE status IN ('running', 'paused', 'ended');
CREATE INDEX session_events_tenant_idx        ON session_events (tenant_id, created_at DESC);
CREATE INDEX transactions_tenant_created_idx  ON transactions (tenant_id, created_at DESC);
CREATE INDEX transaction_items_tenant_idx     ON transaction_items (tenant_id);
CREATE INDEX device_calls_tenant_idx          ON device_calls (tenant_id, status, created_at DESC);
CREATE INDEX members_tenant_name_idx          ON members (tenant_id, LOWER(name));
CREATE INDEX member_ledger_tenant_idx         ON member_ledger (tenant_id, created_at);
CREATE INDEX shifts_tenant_opened_idx         ON shifts (tenant_id, opened_at DESC);
CREATE INDEX bookings_tenant_start_idx        ON bookings (tenant_id, start_at);
CREATE INDEX rate_rules_tenant_idx            ON rate_rules (tenant_id);
CREATE INDEX session_orders_tenant_idx        ON session_orders (tenant_id);
CREATE INDEX session_pauses_tenant_idx        ON session_pauses (tenant_id);
