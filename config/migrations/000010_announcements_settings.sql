-- ── Pengumuman & pengaturan platform ─────────────────────────────────────

-- Pengumuman tim Sissi untuk semua rental (banner di aplikasi kasir).
CREATE TABLE platform_announcements (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title      TEXT NOT NULL,
    body       TEXT NOT NULL DEFAULT '',
    level      TEXT NOT NULL DEFAULT 'info' CHECK (level IN ('info', 'warning', 'danger')),
    starts_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ends_at    TIMESTAMPTZ,
    is_active  BOOLEAN NOT NULL DEFAULT TRUE,
    created_by TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ends_at IS NULL OR ends_at > starts_at)
);
CREATE INDEX platform_announcements_window_idx ON platform_announcements (starts_at DESC) WHERE is_active;

-- Pengaturan platform: tepat satu baris (id = TRUE).
-- trial_days NULL = pakai env TRIAL_DAYS (default 14) sampai diatur admin.
-- enforce_expiry default FALSE: trial/langganan habis belum diblokir.
CREATE TABLE platform_settings (
    id               BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
    trial_days       INT CHECK (trial_days BETWEEN 1 AND 365),
    contact_whatsapp TEXT NOT NULL DEFAULT '',
    contact_email    TEXT NOT NULL DEFAULT '',
    pricing_note     TEXT NOT NULL DEFAULT '',
    show_pricing     BOOLEAN NOT NULL DEFAULT FALSE,
    enforce_expiry   BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at       TIMESTAMPTZ,
    updated_by       TEXT NOT NULL DEFAULT ''
);
INSERT INTO platform_settings (id) VALUES (TRUE) ON CONFLICT (id) DO NOTHING;
