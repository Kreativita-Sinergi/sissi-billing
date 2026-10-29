-- ── Bantuan pemilik rental (Admin Sissi) ─────────────────────────────────
-- must_change_password: password sementara dari Admin Sissi (reset / akun
-- admin baru) wajib diganti saat login berikutnya; dihapus saat ganti
-- password.
ALTER TABLE users ADD COLUMN must_change_password BOOLEAN NOT NULL DEFAULT FALSE;

-- Catatan internal tim Sissi per rental (tidak terlihat oleh rental).
CREATE TABLE tenant_notes (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  UUID NOT NULL REFERENCES tenants (id),
    body       TEXT NOT NULL CHECK (length(body) BETWEEN 1 AND 2000),
    author     TEXT NOT NULL DEFAULT '',
    author_id  UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX tenant_notes_tenant_idx ON tenant_notes (tenant_id, created_at DESC);
