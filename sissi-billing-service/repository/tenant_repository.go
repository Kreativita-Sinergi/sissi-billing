package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const tenantColumns = `t.id, t.name, t.status, t.trial_ends_at, t.phone, t.kind, t.paid_until, t.plan, t.created_at, t.updated_at, t.sync_mode`

// TenantRepository mengurus tabel tenants. Berbeda dengan repository lain,
// id tenant selalu diberikan eksplisit (bukan dari ctx) karena dipakai
// sebelum tenant diketahui: login, pendaftaran, middleware, scheduler.
type TenantRepository interface {
	Create(context.Context, entity.Tenant) (entity.Tenant, error)
	FindById(context.Context, uuid.UUID) (entity.Tenant, error)
	// FindByUser: tenant pemilik akun yang masih aktif (tidak dihapus /
	// dinonaktifkan). Dipakai middleware di setiap request.
	FindByUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error)
}

type tenantConnection struct{ db *pgxpool.Pool }

func NewTenantRepository(db *pgxpool.Pool) TenantRepository { return &tenantConnection{db: db} }

func scanTenant(row pgx.Row) (t entity.Tenant, err error) {
	err = row.Scan(&t.Id, &t.Name, &t.Status, &t.TrialEndsAt, &t.Phone, &t.Kind, &t.PaidUntil, &t.Plan, &t.CreatedAt, &t.UpdatedAt, &t.SyncMode)
	return
}

func (c *tenantConnection) Create(ctx context.Context, t entity.Tenant) (entity.Tenant, error) {
	// Selalu rental: tenant platform hanya dibuat migrasi/seeder dengan id
	// tetap (entity.PlatformTenantID), tidak pernah lewat pendaftaran.
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO tenants AS t (name, status, trial_ends_at, phone, kind)
		VALUES ($1,$2,$3,$4,'rental') RETURNING `+tenantColumns, t.Name, t.Status, t.TrialEndsAt, t.Phone))
}

func (c *tenantConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM tenants t WHERE t.id=$1`, id))
}

func (c *tenantConnection) FindByUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM users u JOIN tenants t ON t.id = u.tenant_id
		WHERE u.id=$1 AND u.deleted_at IS NULL AND u.is_active`, userID))
}
