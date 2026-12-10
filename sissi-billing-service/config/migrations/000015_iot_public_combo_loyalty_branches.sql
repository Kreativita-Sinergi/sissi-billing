-- Fitur baru: Kontrol daya IoT, halaman publik booking & QR meja,
-- paket kombo F&B, poin loyalitas member, dan grup multi-cabang pemilik.

-- ── 1. Kontrol daya / IoT pada stations ───────────────────────────────────
ALTER TABLE stations
    ADD COLUMN IF NOT EXISTS iot_enabled       BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS iot_provider      TEXT    NOT NULL DEFAULT '' CHECK (iot_provider IN ('', 'webhook', 'tasmota', 'esphome', 'tuya_bridge', 'hdmi_cec')),
    ADD COLUMN IF NOT EXISTS iot_endpoint      TEXT    NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS iot_device_id     TEXT    NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS iot_token         TEXT    NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS iot_auto_on       BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS iot_auto_off      BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS iot_off_delay_sec INT     NOT NULL DEFAULT 15 CHECK (iot_off_delay_sec BETWEEN 0 AND 600);

-- ── 2. Slug rental publik & panggilan QR meja tanpa TV ───────────────────
ALTER TABLE tenants ADD COLUMN IF NOT EXISTS slug TEXT;

-- Isi slug unik otomatis untuk rental yang sudah ada.
WITH base AS (
    SELECT id,
           COALESCE(
               NULLIF(TRIM(BOTH '-' FROM REGEXP_REPLACE(LOWER(name), '[^a-z0-9]+', '-', 'g')), ''),
               'rental'
           ) AS raw_slug
    FROM tenants
    WHERE slug IS NULL OR slug = ''
),
ranked AS (
    SELECT id, raw_slug, ROW_NUMBER() OVER (PARTITION BY raw_slug ORDER BY id) AS rn
    FROM base
)
UPDATE tenants t
SET slug = CASE
    WHEN r.rn = 1 THEN r.raw_slug
    ELSE r.raw_slug || '-' || SUBSTRING(REPLACE(t.id::text, '-', ''), 1, 6)
END
FROM ranked r
WHERE t.id = r.id;

CREATE UNIQUE INDEX IF NOT EXISTS tenants_slug_uq
    ON tenants (LOWER(slug)) WHERE slug IS NOT NULL AND slug <> '';

-- Panggilan dari QR meja boleh tanpa TV yang dipasangkan.
ALTER TABLE device_calls ALTER COLUMN device_id DROP NOT NULL;
ALTER TABLE device_calls ADD COLUMN IF NOT EXISTS source TEXT NOT NULL DEFAULT 'device'
    CHECK (source IN ('device', 'qr'));

-- ── 3. Paket Kombo (Main + F&B) & Member Loyalty Points ──────────────────
CREATE TABLE IF NOT EXISTS package_items (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  UUID NOT NULL REFERENCES tenants (id),
    package_id UUID NOT NULL,
    product_id UUID NOT NULL,
    qty        INT  NOT NULL CHECK (qty > 0),
    UNIQUE (package_id, product_id),
    FOREIGN KEY (tenant_id, package_id) REFERENCES packages (tenant_id, id) ON DELETE CASCADE,
    FOREIGN KEY (tenant_id, product_id) REFERENCES products (tenant_id, id)
);
CREATE INDEX IF NOT EXISTS package_items_tenant_pkg_idx ON package_items (tenant_id, package_id);

ALTER TABLE session_orders
    ADD COLUMN IF NOT EXISTS note     TEXT    NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS is_combo BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE members
    ADD COLUMN IF NOT EXISTS loyalty_points BIGINT NOT NULL DEFAULT 0 CHECK (loyalty_points >= 0);

CREATE TABLE IF NOT EXISTS member_point_ledger (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id      UUID NOT NULL REFERENCES tenants (id),
    member_id      UUID NOT NULL,
    transaction_id UUID,
    delta          BIGINT NOT NULL,
    balance_after  BIGINT NOT NULL CHECK (balance_after >= 0),
    kind           TEXT NOT NULL CHECK (kind IN ('earn', 'redeem', 'adjust', 'void_refund')),
    note           TEXT NOT NULL DEFAULT '',
    user_name      TEXT NOT NULL DEFAULT '',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    FOREIGN KEY (tenant_id, member_id) REFERENCES members (tenant_id, id),
    FOREIGN KEY (tenant_id, transaction_id) REFERENCES transactions (tenant_id, id)
);
CREATE INDEX IF NOT EXISTS member_point_ledger_member_idx
    ON member_point_ledger (tenant_id, member_id, created_at DESC);

ALTER TABLE settings
    ADD COLUMN IF NOT EXISTS loyalty_enabled        BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS loyalty_earn_per_rp    BIGINT  NOT NULL DEFAULT 10000 CHECK (loyalty_earn_per_rp >= 0),
    ADD COLUMN IF NOT EXISTS loyalty_point_value_rp BIGINT  NOT NULL DEFAULT 500   CHECK (loyalty_point_value_rp >= 0);

ALTER TABLE transactions
    ADD COLUMN IF NOT EXISTS points_earned   BIGINT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS points_redeemed BIGINT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS points_discount BIGINT NOT NULL DEFAULT 0;

-- ── 4. Grup Multi-Cabang Pemilik ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS tenant_groups (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name       TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE tenants ADD COLUMN IF NOT EXISTS branch_group_id UUID REFERENCES tenant_groups (id);
CREATE INDEX IF NOT EXISTS tenants_branch_group_idx
    ON tenants (branch_group_id) WHERE branch_group_id IS NOT NULL;
