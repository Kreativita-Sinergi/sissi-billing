-- Skema awal Sissi Billing. Semua uang disimpan dalam rupiah utuh (BIGINT),
-- semua waktu dalam TIMESTAMPTZ supaya laporan harian tetap benar walau
-- server dipindah zona waktu.

CREATE TABLE IF NOT EXISTS users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name          TEXT NOT NULL,
    username      TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    role          TEXT NOT NULL CHECK (role IN ('owner', 'kasir')),
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ
);
CREATE UNIQUE INDEX IF NOT EXISTS users_username_uq ON users (LOWER(username)) WHERE deleted_at IS NULL;

-- Satu baris saja (id = 1): pengaturan rental.
CREATE TABLE IF NOT EXISTS settings (
    id                  SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    business_name       TEXT NOT NULL DEFAULT 'Sissi Game Center',
    address             TEXT NOT NULL DEFAULT '',
    phone               TEXT NOT NULL DEFAULT '',
    warn_before_minutes INT NOT NULL DEFAULT 5,
    tax_percent         NUMERIC(5, 2) NOT NULL DEFAULT 0,
    receipt_footer      TEXT NOT NULL DEFAULT 'Terima kasih, sampai main lagi!',
    idle_message        TEXT NOT NULL DEFAULT 'Silakan hubungi kasir untuk mulai bermain',
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS rate_plans (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name             TEXT NOT NULL,
    console_type     TEXT NOT NULL,
    price_per_hour   BIGINT NOT NULL CHECK (price_per_hour >= 0),
    min_minutes      INT NOT NULL DEFAULT 0 CHECK (min_minutes >= 0),
    rounding_minutes INT NOT NULL DEFAULT 1 CHECK (rounding_minutes >= 1),
    is_active        BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at       TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS packages (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name             TEXT NOT NULL,
    console_type     TEXT NOT NULL DEFAULT '',
    duration_minutes INT NOT NULL CHECK (duration_minutes > 0),
    price            BIGINT NOT NULL CHECK (price >= 0),
    is_active        BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at       TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS stations (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code         TEXT NOT NULL,
    name         TEXT NOT NULL,
    console_type TEXT NOT NULL,
    rate_plan_id UUID NOT NULL REFERENCES rate_plans (id),
    sort_order   INT NOT NULL DEFAULT 0,
    is_active    BOOLEAN NOT NULL DEFAULT TRUE,
    note         TEXT NOT NULL DEFAULT '',
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ
);
CREATE UNIQUE INDEX IF NOT EXISTS stations_code_uq ON stations (LOWER(code)) WHERE deleted_at IS NULL;

-- Aplikasi Android TV. Token disimpan sebagai hash SHA-256; nilai aslinya
-- hanya dipegang perangkat.
CREATE TABLE IF NOT EXISTS devices (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name         TEXT NOT NULL DEFAULT '',
    token_hash   TEXT NOT NULL UNIQUE,
    pair_code    TEXT,
    station_id   UUID REFERENCES stations (id),
    model        TEXT NOT NULL DEFAULT '',
    app_version  TEXT NOT NULL DEFAULT '',
    ip_address   TEXT NOT NULL DEFAULT '',
    last_seen_at TIMESTAMPTZ,
    paired_at    TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX IF NOT EXISTS devices_station_uq ON devices (station_id) WHERE station_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS devices_pair_code_uq ON devices (pair_code) WHERE pair_code IS NOT NULL;

-- Sesi main. billing_mode:
--   open    = argo jalan, ditagih per menit sesuai tarif;
--   package = paket waktu prabayar, berhenti otomatis saat ends_at.
-- status: running → paused ↔ running → ended (waktu habis / distop) → paid.
CREATE TABLE IF NOT EXISTS sessions (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    number           TEXT NOT NULL UNIQUE,
    station_id       UUID NOT NULL REFERENCES stations (id),
    rate_plan_id     UUID REFERENCES rate_plans (id),
    package_id       UUID REFERENCES packages (id),
    package_name     TEXT NOT NULL DEFAULT '',
    billing_mode     TEXT NOT NULL CHECK (billing_mode IN ('open', 'package')),
    status           TEXT NOT NULL CHECK (status IN ('running', 'paused', 'ended', 'paid', 'cancelled')),
    customer_name    TEXT NOT NULL DEFAULT '',
    price_per_hour   BIGINT NOT NULL DEFAULT 0,
    min_minutes      INT NOT NULL DEFAULT 0,
    rounding_minutes INT NOT NULL DEFAULT 1,
    booked_minutes   INT NOT NULL DEFAULT 0,
    booked_amount    BIGINT NOT NULL DEFAULT 0,
    rental_amount    BIGINT NOT NULL DEFAULT 0,
    started_at       TIMESTAMPTZ NOT NULL,
    ends_at          TIMESTAMPTZ,
    ended_at         TIMESTAMPTZ,
    paused_at        TIMESTAMPTZ,
    paused_seconds   BIGINT NOT NULL DEFAULT 0,
    warned_at        TIMESTAMPTZ,
    note             TEXT NOT NULL DEFAULT '',
    created_by       UUID REFERENCES users (id),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- Satu stasiun hanya boleh punya satu sesi yang belum dibayar.
CREATE UNIQUE INDEX IF NOT EXISTS sessions_station_active_uq ON sessions (station_id)
    WHERE status IN ('running', 'paused', 'ended');
CREATE INDEX IF NOT EXISTS sessions_started_at_idx ON sessions (started_at);

CREATE TABLE IF NOT EXISTS session_events (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES sessions (id) ON DELETE CASCADE,
    station_id UUID NOT NULL REFERENCES stations (id),
    type       TEXT NOT NULL,
    message    TEXT NOT NULL DEFAULT '',
    user_name  TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS session_events_session_idx ON session_events (session_id, created_at);
CREATE INDEX IF NOT EXISTS session_events_created_idx ON session_events (created_at DESC);

CREATE TABLE IF NOT EXISTS products (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name       TEXT NOT NULL,
    category   TEXT NOT NULL DEFAULT 'Makanan',
    price      BIGINT NOT NULL CHECK (price >= 0),
    -- NULL = stok tidak dihitung.
    stock      INT,
    is_active  BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- Pesanan F&B yang menempel di sesi sampai sesi dibayar.
CREATE TABLE IF NOT EXISTS session_orders (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id   UUID NOT NULL REFERENCES sessions (id) ON DELETE CASCADE,
    product_id   UUID NOT NULL REFERENCES products (id),
    product_name TEXT NOT NULL,
    price        BIGINT NOT NULL,
    qty          INT NOT NULL CHECK (qty > 0),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS session_orders_session_idx ON session_orders (session_id);

CREATE TABLE IF NOT EXISTS transactions (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    number         TEXT NOT NULL UNIQUE,
    session_id     UUID REFERENCES sessions (id),
    station_name   TEXT NOT NULL DEFAULT '',
    customer_name  TEXT NOT NULL DEFAULT '',
    rental_amount  BIGINT NOT NULL DEFAULT 0,
    fnb_amount     BIGINT NOT NULL DEFAULT 0,
    discount       BIGINT NOT NULL DEFAULT 0,
    tax            BIGINT NOT NULL DEFAULT 0,
    total          BIGINT NOT NULL,
    paid           BIGINT NOT NULL,
    change_amount  BIGINT NOT NULL DEFAULT 0,
    payment_method TEXT NOT NULL CHECK (payment_method IN ('cash', 'qris', 'transfer', 'debit')),
    play_seconds   BIGINT NOT NULL DEFAULT 0,
    status         TEXT NOT NULL DEFAULT 'paid' CHECK (status IN ('paid', 'void')),
    note           TEXT NOT NULL DEFAULT '',
    cashier_id     UUID REFERENCES users (id),
    cashier_name   TEXT NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    voided_at      TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS transactions_created_idx ON transactions (created_at DESC);

CREATE TABLE IF NOT EXISTS transaction_items (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_id UUID NOT NULL REFERENCES transactions (id) ON DELETE CASCADE,
    kind           TEXT NOT NULL CHECK (kind IN ('rental', 'product')),
    product_id     UUID REFERENCES products (id),
    name           TEXT NOT NULL,
    qty            INT NOT NULL,
    price          BIGINT NOT NULL,
    subtotal       BIGINT NOT NULL
);
CREATE INDEX IF NOT EXISTS transaction_items_trx_idx ON transaction_items (transaction_id);

-- Panggilan dari TV: minta bantuan, pesan makanan, tambah waktu.
CREATE TABLE IF NOT EXISTS device_calls (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id  UUID NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
    station_id UUID REFERENCES stations (id),
    kind       TEXT NOT NULL CHECK (kind IN ('help', 'order', 'extend', 'other')),
    message    TEXT NOT NULL DEFAULT '',
    status     TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'done')),
    handled_by TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    handled_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS device_calls_open_idx ON device_calls (status, created_at DESC);

-- Penomoran harian atomik (SS-20261028-0001, TRX-20261028-0001).
CREATE TABLE IF NOT EXISTS counters (
    key   TEXT PRIMARY KEY,
    value BIGINT NOT NULL
);
