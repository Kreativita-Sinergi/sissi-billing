-- ── Member & saldo ───────────────────────────────────────────────────────
-- Saldo dalam rupiah. Setiap perubahan saldo tercatat di member_ledger
-- (isi ulang, bayar, refund, koreksi) dengan saldo setelahnya.
CREATE TABLE IF NOT EXISTS members (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code       TEXT NOT NULL,
    name       TEXT NOT NULL,
    phone      TEXT NOT NULL DEFAULT '',
    balance    BIGINT NOT NULL DEFAULT 0 CHECK (balance >= 0),
    note       TEXT NOT NULL DEFAULT '',
    is_active  BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);
CREATE UNIQUE INDEX IF NOT EXISTS members_code_uq ON members (LOWER(code)) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS members_name_idx ON members (LOWER(name));

CREATE TABLE IF NOT EXISTS member_ledger (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id      UUID NOT NULL REFERENCES members (id),
    type           TEXT NOT NULL CHECK (type IN ('topup', 'payment', 'refund', 'adjust')),
    amount         BIGINT NOT NULL,
    bonus          BIGINT NOT NULL DEFAULT 0,
    balance_after  BIGINT NOT NULL,
    payment_method TEXT NOT NULL DEFAULT '',
    paid           BIGINT NOT NULL DEFAULT 0,
    transaction_id UUID REFERENCES transactions (id),
    shift_id       UUID REFERENCES shifts (id),
    note           TEXT NOT NULL DEFAULT '',
    user_name      TEXT NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS member_ledger_member_idx ON member_ledger (member_id, created_at DESC);
CREATE INDEX IF NOT EXISTS member_ledger_shift_idx ON member_ledger (shift_id);

ALTER TABLE sessions ADD COLUMN IF NOT EXISTS member_id UUID REFERENCES members (id);
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS member_id UUID REFERENCES members (id);
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_payment_method_check;
ALTER TABLE transactions ADD CONSTRAINT transactions_payment_method_check
    CHECK (payment_method IN ('cash', 'qris', 'transfer', 'debit', 'balance'));

-- ── Tarif berdasarkan jam ────────────────────────────────────────────────
-- Aturan menimpa harga dasar rate_plan pada hari & jam tertentu.
-- Menit dihitung dari tengah malam; end_minute < start_minute berarti
-- melewati tengah malam (mis. 22:00–02:00). days = ISO weekday 1 (Sen)–7 (Min).
CREATE TABLE IF NOT EXISTS rate_rules (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rate_plan_id   UUID NOT NULL REFERENCES rate_plans (id) ON DELETE CASCADE,
    name           TEXT NOT NULL,
    days           INT[] NOT NULL DEFAULT '{1,2,3,4,5,6,7}',
    start_minute   INT NOT NULL CHECK (start_minute BETWEEN 0 AND 1439),
    end_minute     INT NOT NULL CHECK (end_minute BETWEEN 0 AND 1440),
    price_per_hour BIGINT NOT NULL CHECK (price_per_hour >= 0),
    is_active      BOOLEAN NOT NULL DEFAULT TRUE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS rate_rules_plan_idx ON rate_rules (rate_plan_id);

-- Interval jeda per sesi, supaya argo dengan tarif berbeda per jam bisa
-- dihitung tepat menit demi menit.
CREATE TABLE IF NOT EXISTS session_pauses (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES sessions (id) ON DELETE CASCADE,
    paused_at  TIMESTAMPTZ NOT NULL,
    resumed_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS session_pauses_session_idx ON session_pauses (session_id);

-- ── Booking ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS bookings (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id       UUID NOT NULL REFERENCES stations (id),
    member_id        UUID REFERENCES members (id),
    customer_name    TEXT NOT NULL,
    phone            TEXT NOT NULL DEFAULT '',
    start_at         TIMESTAMPTZ NOT NULL,
    duration_minutes INT NOT NULL CHECK (duration_minutes > 0),
    package_id       UUID REFERENCES packages (id),
    status           TEXT NOT NULL DEFAULT 'booked' CHECK (status IN ('booked', 'checked_in', 'cancelled', 'no_show')),
    session_id       UUID REFERENCES sessions (id),
    note             TEXT NOT NULL DEFAULT '',
    created_by       TEXT NOT NULL DEFAULT '',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS bookings_station_start_idx ON bookings (station_id, start_at);
CREATE INDEX IF NOT EXISTS bookings_start_idx ON bookings (start_at);

ALTER TABLE settings ADD COLUMN IF NOT EXISTS booking_hold_minutes INT NOT NULL DEFAULT 15;
