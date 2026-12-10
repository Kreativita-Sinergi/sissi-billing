-- ── Log aktivitas Admin Sissi ────────────────────────────────────────────
-- Setiap perubahan lewat /api/v1/admin/* dicatat (siapa, apa, rental mana).
-- actor_id tanpa foreign key: log tetap utuh walau akun admin dihapus.
CREATE TABLE admin_audit_log (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id   UUID,
    actor_name TEXT NOT NULL DEFAULT '',
    action     TEXT NOT NULL,
    tenant_id  UUID REFERENCES tenants (id),
    target     TEXT NOT NULL DEFAULT '',
    detail     JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX admin_audit_log_created_idx ON admin_audit_log (created_at DESC);
CREATE INDEX admin_audit_log_tenant_idx ON admin_audit_log (tenant_id, created_at DESC);
CREATE INDEX admin_audit_log_action_idx ON admin_audit_log (action, created_at DESC);
