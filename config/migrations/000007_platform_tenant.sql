-- ── Tenant khusus Admin Sissi ─────────────────────────────────────────────
-- Dulu Admin Sissi = akun di PLATFORM_ADMINS yang berada di rental bawaan,
-- jadi akun "admin" sekaligus pemilik rental demo DAN admin platform.
-- Sekarang admin platform punya tenant sendiri (kind = 'platform') yang
-- bukan rental: tidak muncul di daftar Admin Sissi, tidak punya masa uji
-- coba, dan tidak bisa dinonaktifkan. Rental bawaan menjadi rental biasa.

ALTER TABLE tenants ADD COLUMN kind TEXT NOT NULL DEFAULT 'rental'
    CHECK (kind IN ('rental', 'platform'));

INSERT INTO tenants (id, name, status, trial_ends_at, kind)
VALUES ('00000000-0000-0000-0000-0000000000ad', 'Sissi (Admin)', 'active', NULL, 'platform')
ON CONFLICT (id) DO UPDATE SET kind = 'platform', status = 'active', trial_ends_at = NULL;

-- Hanya tenant di atas yang boleh 'platform', dan selalu aktif tanpa trial.
ALTER TABLE tenants ADD CONSTRAINT tenants_platform_ck CHECK (
    kind = 'rental'
    OR (id = '00000000-0000-0000-0000-0000000000ad' AND status = 'active' AND trial_ends_at IS NULL)
);

-- Kode lain mengandalkan satu baris pengaturan per tenant.
INSERT INTO settings (tenant_id, business_name)
VALUES ('00000000-0000-0000-0000-0000000000ad', 'Sissi (Admin)')
ON CONFLICT (tenant_id) DO NOTHING;
