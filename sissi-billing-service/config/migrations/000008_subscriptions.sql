-- ── Langganan rental ─────────────────────────────────────────────────────
-- Admin Sissi mencatat pembayaran langganan; setiap pembayaran memperpanjang
-- tenants.paid_until sebanyak N bulan dari max(sekarang, paid_until).
-- Semua perubahan bersifat tambahan (kolom NULL / DEFAULT konstanta, tabel
-- baru), jadi aman di atas data produksi dan tidak menulis ulang tabel.

ALTER TABLE tenants ADD COLUMN paid_until TIMESTAMPTZ;
ALTER TABLE tenants ADD COLUMN plan TEXT NOT NULL DEFAULT '';

-- Tenant platform (tim Sissi) bukan rental: tidak pernah berlangganan.
ALTER TABLE tenants ADD CONSTRAINT tenants_platform_paid_ck CHECK (kind = 'rental' OR paid_until IS NULL);

CREATE TABLE subscription_payments (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        UUID NOT NULL REFERENCES tenants (id),
    amount           BIGINT NOT NULL CHECK (amount >= 0),
    months           INT NOT NULL CHECK (months BETWEEN 1 AND 36),
    plan             TEXT NOT NULL DEFAULT '',
    method           TEXT NOT NULL CHECK (method IN ('cash', 'transfer', 'qris')),
    paid_at          TIMESTAMPTZ NOT NULL,
    note             TEXT NOT NULL DEFAULT '',
    -- Masa langganan yang dibayar: period_start = max(created_at, akhir
    -- pembayaran sebelumnya), period_end = period_start + months.
    period_start     TIMESTAMPTZ NOT NULL,
    period_end       TIMESTAMPTZ NOT NULL,
    -- Status rental sebelum pembayaran pertama; dipulihkan bila semua
    -- pembayaran dihapus (salah catat).
    prev_status      TEXT NOT NULL CHECK (prev_status IN ('trial', 'active', 'suspended')),
    recorded_by      UUID,
    recorded_by_name TEXT NOT NULL DEFAULT '',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX subscription_payments_tenant_idx ON subscription_payments (tenant_id, created_at);
CREATE INDEX subscription_payments_paid_at_idx ON subscription_payments (paid_at);
