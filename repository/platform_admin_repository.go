package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// PlatformAdminRepository: query LINTAS TENANT untuk halaman Admin Sissi.
//
// Ini satu-satunya repository yang sengaja membaca data semua rental. Semua
// method diawali "Admin", menerima id tenant secara eksplisit (tidak memakai
// tenant di ctx), hanya melihat tenant berjenis rental (tenant platform tim
// Sissi tidak pernah ikut: tidak di daftar, ringkasan, detail, maupun
// perubahan), dan hanya disuntikkan ke service.AdminService, yang hanya
// dipanggil dari rute /api/v1/admin/* di belakang middleware
// RequirePlatformAdmin. Jangan memakainya dari service lain.
type PlatformAdminRepository interface {
	// AdminListTenants: semua rental (terbaru dulu) dengan pemilik, jumlah
	// data, dan aktivitas 30 hari terakhir dalam satu query.
	AdminListTenants(ctx context.Context, f AdminTenantFilter) ([]entity.TenantOverview, error)
	// AdminFindTenant: satu rental dengan data yang sama seperti daftar.
	AdminFindTenant(ctx context.Context, id uuid.UUID, now time.Time) (entity.TenantOverview, error)
	// AdminSummarizeTenants: jumlah rental per status (tanpa filter).
	AdminSummarizeTenants(ctx context.Context, now time.Time) (entity.TenantSummary, error)
	// AdminTenantSales: jumlah & total transaksi lunas rental sejak `since`.
	AdminTenantSales(ctx context.Context, id uuid.UUID, since time.Time) (count int, revenue int64, err error)
	// AdminListTenantUsers: akun (pemilik & kasir) milik satu rental.
	AdminListTenantUsers(ctx context.Context, id uuid.UUID) ([]entity.User, error)
	// AdminUpdateTenant menyimpan nama, status, dan akhir masa uji coba.
	AdminUpdateTenant(ctx context.Context, t entity.Tenant) (entity.Tenant, error)
}

// AdminTenantFilter: Search dicocokkan (tanpa huruf besar/kecil) ke nama
// rental, nama/username pemilik, dan HP. Status: ” (semua), trial (masih
// berjalan), trial_expired, active, suspended.
type AdminTenantFilter struct {
	Search string
	Status string
	Now    time.Time
}

type platformAdminConnection struct{ db *pgxpool.Pool }

func NewPlatformAdminRepository(db *pgxpool.Pool) PlatformAdminRepository {
	return &platformAdminConnection{db: db}
}

// tenantOverviewQuery: $1 = awal jendela 30 hari. Subquery
// per tenant (LATERAL) memakai indeks (tenant_id, …) masing-masing tabel,
// jadi tetap satu query berapa pun jumlah rental.
const tenantOverviewQuery = `SELECT ` + tenantColumns + `,
		COALESCE(o.name, ''), COALESCE(o.username, ''),
		COALESCE(NULLIF(t.phone, ''), st.phone, ''),
		(SELECT COUNT(*) FROM stations s WHERE s.tenant_id = t.id AND s.deleted_at IS NULL),
		(SELECT COUNT(*) FROM devices d WHERE d.tenant_id = t.id),
		u.users, u.last_login_at,
		ss.last_session_at, ss.sessions_30d,
		rv.revenue_30d
	FROM tenants t
	LEFT JOIN settings st ON st.tenant_id = t.id
	LEFT JOIN LATERAL (
		SELECT ou.name, ou.username FROM users ou
		WHERE ou.tenant_id = t.id AND ou.role = 'owner' AND ou.deleted_at IS NULL
		ORDER BY ou.created_at LIMIT 1
	) o ON TRUE
	LEFT JOIN LATERAL (
		SELECT COUNT(*) AS users, MAX(au.last_login_at) AS last_login_at FROM users au
		WHERE au.tenant_id = t.id AND au.deleted_at IS NULL
	) u ON TRUE
	LEFT JOIN LATERAL (
		SELECT MAX(se.started_at) AS last_session_at,
			COUNT(*) FILTER (WHERE se.started_at >= $1 AND se.status <> 'cancelled') AS sessions_30d
		FROM sessions se WHERE se.tenant_id = t.id
	) ss ON TRUE
	LEFT JOIN LATERAL (
		SELECT COALESCE(SUM(tx.total), 0)::bigint AS revenue_30d FROM transactions tx
		WHERE tx.tenant_id = t.id AND tx.status = 'paid' AND tx.created_at >= $1
	) rv ON TRUE
	WHERE t.kind = 'rental'`

func scanTenantOverview(row pgx.Row) (o entity.TenantOverview, err error) {
	t := &o.Tenant
	err = row.Scan(&t.Id, &t.Name, &t.Status, &t.TrialEndsAt, &t.Phone, &t.Kind, &t.CreatedAt, &t.UpdatedAt,
		&o.OwnerName, &o.OwnerUsername, &o.ContactPhone,
		&o.Stations, &o.Devices, &o.Users, &o.LastLoginAt,
		&o.LastSessionAt, &o.Sessions30d, &o.Revenue30d)
	return
}

func window30d(now time.Time) time.Time { return now.AddDate(0, 0, -30) }

func (c *platformAdminConnection) AdminListTenants(ctx context.Context, f AdminTenantFilter) ([]entity.TenantOverview, error) {
	rows, err := conn(ctx, c.db).Query(ctx, tenantOverviewQuery+`
		AND ($3 = '' OR strpos(LOWER(t.name), $3) > 0 OR strpos(LOWER(COALESCE(o.name, '')), $3) > 0
			OR strpos(LOWER(COALESCE(o.username, '')), $3) > 0 OR strpos(t.phone, $3) > 0)
		AND CASE $4
			WHEN '' THEN TRUE
			WHEN 'trial' THEN t.status = 'trial' AND (t.trial_ends_at IS NULL OR t.trial_ends_at > $2)
			WHEN 'trial_expired' THEN t.status = 'trial' AND t.trial_ends_at <= $2
			ELSE t.status = $4
		END
		ORDER BY t.created_at DESC, t.id`, window30d(f.Now), f.Now, f.Search, f.Status)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.TenantOverview{}
	for rows.Next() {
		o, err := scanTenantOverview(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, o)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminFindTenant(ctx context.Context, id uuid.UUID, now time.Time) (entity.TenantOverview, error) {
	return scanTenantOverview(conn(ctx, c.db).QueryRow(ctx, tenantOverviewQuery+` AND t.id = $2`, window30d(now), id))
}

func (c *platformAdminConnection) AdminSummarizeTenants(ctx context.Context, now time.Time) (s entity.TenantSummary, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*),
			COUNT(*) FILTER (WHERE status = 'trial' AND (trial_ends_at IS NULL OR trial_ends_at > $1)),
			COUNT(*) FILTER (WHERE status = 'trial' AND trial_ends_at <= $1),
			COUNT(*) FILTER (WHERE status = 'active'),
			COUNT(*) FILTER (WHERE status = 'suspended')
		FROM tenants WHERE kind = 'rental'`, now).Scan(&s.Total, &s.Trial, &s.TrialExpired, &s.Active, &s.Suspended)
	return
}

func (c *platformAdminConnection) AdminTenantSales(ctx context.Context, id uuid.UUID, since time.Time) (count int, revenue int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*), COALESCE(SUM(total), 0)::bigint FROM transactions
		WHERE tenant_id = $1 AND status = 'paid' AND created_at >= $2`, id, since).Scan(&count, &revenue)
	return
}

func (c *platformAdminConnection) AdminListTenantUsers(ctx context.Context, id uuid.UUID) ([]entity.User, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+userColumns+` FROM users WHERE tenant_id = $1 AND deleted_at IS NULL
		ORDER BY role, name`, id)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.User{}
	for rows.Next() {
		u, err := scanUser(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, u)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminUpdateTenant(ctx context.Context, t entity.Tenant) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `UPDATE tenants AS t SET name = $1, status = $2, trial_ends_at = $3,
		updated_at = NOW() WHERE t.id = $4 AND t.kind = 'rental' RETURNING `+tenantColumns, t.Name, t.Status, t.TrialEndsAt, t.Id))
}
