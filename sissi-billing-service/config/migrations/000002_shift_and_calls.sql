-- Shift kasir: modal awal, tutup kas, selisih. Hanya satu shift yang boleh
-- terbuka sekaligus karena rental memakai satu laci kas.
CREATE TABLE IF NOT EXISTS shifts (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        UUID REFERENCES users (id),
    user_name      TEXT NOT NULL DEFAULT '',
    status         TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    opening_cash   BIGINT NOT NULL DEFAULT 0,
    closing_cash   BIGINT,
    expected_cash  BIGINT,
    cash_sales     BIGINT NOT NULL DEFAULT 0,
    non_cash_sales BIGINT NOT NULL DEFAULT 0,
    transactions   INT NOT NULL DEFAULT 0,
    note           TEXT NOT NULL DEFAULT '',
    closed_by      TEXT NOT NULL DEFAULT '',
    opened_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    closed_at      TIMESTAMPTZ
);
CREATE UNIQUE INDEX IF NOT EXISTS shifts_one_open_uq ON shifts ((status)) WHERE status = 'open';
CREATE INDEX IF NOT EXISTS shifts_opened_idx ON shifts (opened_at DESC);

ALTER TABLE transactions ADD COLUMN IF NOT EXISTS shift_id UUID REFERENCES shifts (id);
CREATE INDEX IF NOT EXISTS transactions_shift_idx ON transactions (shift_id);

-- Panggilan dari TV kini membawa isi terstruktur (item pesanan / paket) supaya
-- kasir cukup menekan "Setujui".
ALTER TABLE device_calls ADD COLUMN IF NOT EXISTS payload JSONB NOT NULL DEFAULT '{}'::jsonb;
