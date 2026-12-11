package repository

import (
	"context"
	"strings"

	"sissi-billing/entity"
	"sissi-billing/helper"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const tenantColumns = `t.id, t.name, COALESCE(t.slug, ''), t.status, t.trial_ends_at, t.phone, t.kind, t.paid_until, t.plan, t.branch_group_id, t.created_at, t.updated_at, t.sync_mode`

// TenantRepository mengurus tabel tenants. Berbeda dengan repository lain,
// id tenant selalu diberikan eksplisit (bukan dari ctx) karena dipakai
// sebelum tenant diketahui: login, pendaftaran, middleware, scheduler.
type TenantRepository interface {
	Create(context.Context, entity.Tenant) (entity.Tenant, error)
	FindById(context.Context, uuid.UUID) (entity.Tenant, error)
	FindBySlug(context.Context, string) (entity.Tenant, error)
	// FindByUser: tenant pemilik akun yang masih aktif (tidak dihapus /
	// dinonaktifkan). Dipakai middleware di setiap request.
	FindByUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error)
	// UserScope: stasiun yang boleh diatur akun (users.station_scope).
	UserScope(ctx context.Context, userID uuid.UUID) (string, error)
}

type tenantConnection struct{ db *pgxpool.Pool }

func NewTenantRepository(db *pgxpool.Pool) TenantRepository { return &tenantConnection{db: db} }

func scanTenant(row pgx.Row) (t entity.Tenant, err error) {
	err = row.Scan(&t.Id, &t.Name, &t.Slug, &t.Status, &t.TrialEndsAt, &t.Phone, &t.Kind, &t.PaidUntil, &t.Plan, &t.BranchGroupId, &t.CreatedAt, &t.UpdatedAt, &t.SyncMode)
	return
}

func (c *tenantConnection) uniqueSlug(ctx context.Context, base string) string {
	slug := helper.Slugify(base)
	db := conn(ctx, c.db)
	for i := 0; i < 10; i++ {
		cand := slug
		if i > 0 {
			cand = slug + "-" + strings.ToLower(helper.RandomDigits(4))
		}
		var exists bool
		if err := db.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM tenants WHERE LOWER(slug)=LOWER($1))`, cand).Scan(&exists); err == nil && !exists {
			return cand
		}
	}
	return slug + "-" + uuid.NewString()[:6]
}

func (c *tenantConnection) Create(ctx context.Context, t entity.Tenant) (entity.Tenant, error) {
	// Selalu rental: tenant platform hanya dibuat migrasi/seeder dengan id
	// tetap (entity.PlatformTenantID), tidak pernah lewat pendaftaran.
	slug := strings.TrimSpace(t.Slug)
	if slug == "" {
		slug = c.uniqueSlug(ctx, t.Name)
	}
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO tenants AS t (name, slug, status, trial_ends_at, phone, kind)
		VALUES ($1,$2,$3,$4,$5,'rental') RETURNING `+tenantColumns, t.Name, slug, t.Status, t.TrialEndsAt, t.Phone))
}

func (c *tenantConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM tenants t WHERE t.id=$1`, id))
}

func (c *tenantConnection) FindBySlug(ctx context.Context, slug string) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM tenants t
		WHERE LOWER(t.slug)=LOWER($1) AND t.kind='rental'`, strings.TrimSpace(slug)))
}

func (c *tenantConnection) FindByUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM users u JOIN tenants t ON t.id = u.tenant_id
		WHERE u.id=$1 AND u.deleted_at IS NULL AND u.is_active`, userID))
}

func (c *tenantConnection) UserScope(ctx context.Context, userID uuid.UUID) (scope string, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT station_scope FROM users WHERE id=$1 AND deleted_at IS NULL`, userID).Scan(&scope)
	return entity.NormalizeScope(scope), err
}
