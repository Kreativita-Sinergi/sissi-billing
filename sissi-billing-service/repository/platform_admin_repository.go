package repository

import (
	"context"
	"encoding/json"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// PlatformAdminRepository: query LINTAS TENANT untuk halaman Admin Sissi.
//
// Ini satu-satunya repository yang sengaja membaca/mengubah data semua
// rental. Semua method diawali "Admin", menerima id tenant secara eksplisit
// (tidak memakai tenant di ctx), hanya melihat tenant berjenis rental
// (tenant platform tim Sissi tidak pernah ikut: tidak di daftar, ringkasan,
// detail, maupun perubahan), dan hanya disuntikkan ke service.AdminService,
// yang hanya dipanggil dari rute /api/v1/admin/* di belakang middleware
// RequirePlatformAdmin. Jangan memakainya dari service lain.
type PlatformAdminRepository interface {
	// ── Rental ──────────────────────────────────────────────────────────
	// AdminListTenants: rental (terbaru dulu, atau yang paling cepat habis
	// bila f.Order = "ends_at") dengan pemilik, jumlah data, dan aktivitas
	// 30 hari terakhir dalam satu query.
	AdminListTenants(ctx context.Context, f AdminTenantFilter) ([]entity.TenantOverview, error)
	// AdminFindTenant: satu rental dengan data yang sama seperti daftar.
	AdminFindTenant(ctx context.Context, id uuid.UUID, now time.Time) (entity.TenantOverview, error)
	// AdminLockTenant: baris rental dikunci (FOR UPDATE) sampai transaksi
	// selesai — untuk perubahan langganan yang berurutan.
	AdminLockTenant(ctx context.Context, id uuid.UUID) (entity.Tenant, error)
	// AdminSummarizeTenants: jumlah rental per status akses (tanpa filter).
	AdminSummarizeTenants(ctx context.Context, now time.Time) (entity.TenantSummary, error)
	// AdminTenantSales: jumlah & total transaksi lunas rental sejak `since`.
	AdminTenantSales(ctx context.Context, id uuid.UUID, since time.Time) (count int, revenue int64, err error)
	// AdminUpdateTenant menyimpan nama, status, dan akhir masa uji coba.
	AdminUpdateTenant(ctx context.Context, t entity.Tenant) (entity.Tenant, error)
	// AdminSetSubscription menyimpan paid_until, plan, dan status rental.
	AdminSetSubscription(ctx context.Context, id uuid.UUID, paidUntil *time.Time, plan, status string) (entity.Tenant, error)

	// ── Beranda ─────────────────────────────────────────────────────────
	// AdminAllSales: transaksi lunas SEMUA rental sejak `since`.
	AdminAllSales(ctx context.Context, since time.Time) (count int, revenue int64, err error)
	// AdminSignupTimes: waktu daftar rental baru sejak `since` (dikelompokkan
	// per tanggal di service, dengan zona bisnis).
	AdminSignupTimes(ctx context.Context, since time.Time) ([]time.Time, error)
	// AdminCountRentalDevices: berapa dari id TV ini yang milik rental.
	AdminCountRentalDevices(ctx context.Context, ids []uuid.UUID) (int, error)
	// AdminSubscriptionTotals: jumlah & total pembayaran langganan dengan
	// paid_at sejak `since`.
	AdminSubscriptionTotals(ctx context.Context, since time.Time) (count int, amount int64, err error)

	// ── Langganan ───────────────────────────────────────────────────────
	// AdminListPayments: pembayaran langganan satu rental, urut dicatat
	// (lama → baru).
	AdminListPayments(ctx context.Context, tenantID uuid.UUID) ([]entity.SubscriptionPayment, error)
	AdminInsertPayment(ctx context.Context, p entity.SubscriptionPayment) (entity.SubscriptionPayment, error)
	AdminDeletePayment(ctx context.Context, tenantID, id uuid.UUID) error
	// AdminUpdatePaymentReplay menyimpan hasil hitung ulang masa langganan.
	AdminUpdatePaymentReplay(ctx context.Context, p entity.SubscriptionPayment) error

	// ── Akun & perangkat rental ─────────────────────────────────────────
	// AdminListTenantUsers: akun (pemilik & kasir) milik satu rental.
	AdminListTenantUsers(ctx context.Context, id uuid.UUID) ([]entity.User, error)
	AdminFindTenantUser(ctx context.Context, tenantID, userID uuid.UUID) (entity.User, error)
	AdminSetUserPassword(ctx context.Context, tenantID, userID uuid.UUID, hash string, mustChange bool) (entity.User, error)
	AdminSetUserActive(ctx context.Context, tenantID, userID uuid.UUID, active bool) (entity.User, error)
	AdminListTenantStations(ctx context.Context, tenantID uuid.UUID) ([]entity.AdminStation, error)
	AdminListTenantDevices(ctx context.Context, tenantID uuid.UUID) ([]entity.AdminDevice, error)

	// ── Catatan internal ────────────────────────────────────────────────
	AdminListNotes(ctx context.Context, tenantID uuid.UUID) ([]entity.TenantNote, error)
	AdminInsertNote(ctx context.Context, n entity.TenantNote) (entity.TenantNote, error)
	// AdminDeleteNote menghapus catatan milik rental itu saja (lainnya → ErrNoRows).
	AdminDeleteNote(ctx context.Context, tenantID, id uuid.UUID) (entity.TenantNote, error)

	// ── Log aktivitas ───────────────────────────────────────────────────
	AdminInsertAudit(ctx context.Context, e entity.AuditEntry) error
	AdminListAudit(ctx context.Context, f AdminAuditFilter) ([]entity.AuditEntry, int64, error)
}

// AdminTenantFilter: Search dicocokkan (tanpa huruf besar/kecil) ke nama
// rental, nama/username pemilik, dan HP. Status: ” (semua), trial (masih
// berjalan), trial_expired, active, subscription_expired, suspended,
// expiring (≤ 7 hari lagi). Order: ” (terbaru) atau "ends_at". Limit 0 =
// tanpa batas.
type AdminTenantFilter struct {
	Search string
	Status string
	Now    time.Time
	Order  string
	Limit  int
}

// AdminAuditFilter: semua kolom opsional. To eksklusif.
type AdminAuditFilter struct {
	TenantId *uuid.UUID
	Action   string
	From     *time.Time
	To       *time.Time
	Page     int
	Limit    int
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
	err = row.Scan(&t.Id, &t.Name, &t.Slug, &t.Status, &t.TrialEndsAt, &t.Phone, &t.Kind, &t.PaidUntil, &t.Plan, &t.BranchGroupId, &t.CreatedAt, &t.UpdatedAt, &t.SyncMode,
		&o.OwnerName, &o.OwnerUsername, &o.ContactPhone,
		&o.Stations, &o.Devices, &o.Users, &o.LastLoginAt,
		&o.LastSessionAt, &o.Sessions30d, &o.Revenue30d)
	return
}

func window30d(now time.Time) time.Time { return now.AddDate(0, 0, -30) }

// accessFilterSQL: filter status akses ($2 = sekarang, $4 = filter). Sama
// dengan entity.Tenant.Access.
const accessFilterSQL = `CASE $4
			WHEN '' THEN TRUE
			WHEN 'trial' THEN t.status = 'trial' AND (t.trial_ends_at IS NULL OR t.trial_ends_at > $2)
			WHEN 'trial_expired' THEN t.status = 'trial' AND t.trial_ends_at <= $2
			WHEN 'active' THEN t.status = 'active' AND (t.paid_until IS NULL OR t.paid_until > $2)
			WHEN 'subscription_expired' THEN t.status = 'active' AND t.paid_until <= $2
			WHEN 'suspended' THEN t.status = 'suspended'
			WHEN 'expiring' THEN
				(t.status = 'trial' AND t.trial_ends_at > $2 AND t.trial_ends_at <= $2 + INTERVAL '7 days')
				OR (t.status = 'active' AND t.paid_until > $2 AND t.paid_until <= $2 + INTERVAL '7 days')
			ELSE FALSE
		END`

func (c *platformAdminConnection) AdminListTenants(ctx context.Context, f AdminTenantFilter) ([]entity.TenantOverview, error) {
	rows, err := conn(ctx, c.db).Query(ctx, tenantOverviewQuery+`
		AND ($3 = '' OR strpos(LOWER(t.name), $3) > 0 OR strpos(LOWER(COALESCE(o.name, '')), $3) > 0
			OR strpos(LOWER(COALESCE(o.username, '')), $3) > 0 OR strpos(t.phone, $3) > 0)
		AND `+accessFilterSQL+`
		ORDER BY CASE WHEN $5 = 'ends_at' THEN CASE WHEN t.status = 'trial' THEN t.trial_ends_at ELSE t.paid_until END END ASC NULLS LAST,
			t.created_at DESC, t.id
		LIMIT NULLIF($6::int, 0)`, window30d(f.Now), f.Now, f.Search, f.Status, f.Order, f.Limit)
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

func (c *platformAdminConnection) AdminLockTenant(ctx context.Context, id uuid.UUID) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `SELECT `+tenantColumns+` FROM tenants t
		WHERE t.id = $1 AND t.kind = 'rental' FOR UPDATE`, id))
}

func (c *platformAdminConnection) AdminSummarizeTenants(ctx context.Context, now time.Time) (s entity.TenantSummary, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*),
			COUNT(*) FILTER (WHERE status = 'trial' AND (trial_ends_at IS NULL OR trial_ends_at > $1)),
			COUNT(*) FILTER (WHERE status = 'trial' AND trial_ends_at <= $1),
			COUNT(*) FILTER (WHERE status = 'active' AND (paid_until IS NULL OR paid_until > $1)),
			COUNT(*) FILTER (WHERE status = 'active' AND paid_until > $1),
			COUNT(*) FILTER (WHERE status = 'active' AND paid_until <= $1),
			COUNT(*) FILTER (WHERE status = 'suspended')
		FROM tenants WHERE kind = 'rental'`, now).
		Scan(&s.Total, &s.Trial, &s.TrialExpired, &s.Active, &s.Subscribed, &s.SubscriptionExpired, &s.Suspended)
	return
}

func (c *platformAdminConnection) AdminTenantSales(ctx context.Context, id uuid.UUID, since time.Time) (count int, revenue int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*), COALESCE(SUM(total), 0)::bigint FROM transactions
		WHERE tenant_id = $1 AND status = 'paid' AND created_at >= $2`, id, since).Scan(&count, &revenue)
	return
}

func (c *platformAdminConnection) AdminUpdateTenant(ctx context.Context, t entity.Tenant) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `UPDATE tenants AS t SET name = $1, status = $2, trial_ends_at = $3,
		updated_at = NOW() WHERE t.id = $4 AND t.kind = 'rental' RETURNING `+tenantColumns, t.Name, t.Status, t.TrialEndsAt, t.Id))
}

func (c *platformAdminConnection) AdminSetSubscription(ctx context.Context, id uuid.UUID, paidUntil *time.Time, plan, status string) (entity.Tenant, error) {
	return scanTenant(conn(ctx, c.db).QueryRow(ctx, `UPDATE tenants AS t SET paid_until = $1, plan = $2, status = $3,
		updated_at = NOW() WHERE t.id = $4 AND t.kind = 'rental' RETURNING `+tenantColumns, paidUntil, plan, status, id))
}

// ── Beranda ──────────────────────────────────────────────────────────────

func (c *platformAdminConnection) AdminAllSales(ctx context.Context, since time.Time) (count int, revenue int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*), COALESCE(SUM(tx.total), 0)::bigint FROM transactions tx
		JOIN tenants t ON t.id = tx.tenant_id AND t.kind = 'rental'
		WHERE tx.status = 'paid' AND tx.created_at >= $1`, since).Scan(&count, &revenue)
	return
}

func (c *platformAdminConnection) AdminSignupTimes(ctx context.Context, since time.Time) ([]time.Time, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT created_at FROM tenants WHERE kind = 'rental' AND created_at >= $1
		ORDER BY created_at`, since)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []time.Time{}
	for rows.Next() {
		var t time.Time
		if err := rows.Scan(&t); err != nil {
			return nil, err
		}
		out = append(out, t)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminCountRentalDevices(ctx context.Context, ids []uuid.UUID) (n int, err error) {
	if len(ids) == 0 {
		return 0, nil
	}
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM devices d JOIN tenants t ON t.id = d.tenant_id AND t.kind = 'rental'
		WHERE d.id = ANY($1)`, ids).Scan(&n)
	return
}

func (c *platformAdminConnection) AdminSubscriptionTotals(ctx context.Context, since time.Time) (count int, amount int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*), COALESCE(SUM(p.amount), 0)::bigint FROM subscription_payments p
		JOIN tenants t ON t.id = p.tenant_id AND t.kind = 'rental' WHERE p.paid_at >= $1`, since).Scan(&count, &amount)
	return
}

// ── Langganan ────────────────────────────────────────────────────────────

const paymentColumns = `id, tenant_id, amount, months, plan, method, paid_at, note, period_start, period_end, prev_status,
	recorded_by, recorded_by_name, created_at`

func scanPayment(row pgx.Row) (p entity.SubscriptionPayment, err error) {
	err = row.Scan(&p.Id, &p.TenantId, &p.Amount, &p.Months, &p.Plan, &p.Method, &p.PaidAt, &p.Note, &p.PeriodStart, &p.PeriodEnd,
		&p.PrevStatus, &p.RecordedBy, &p.RecordedByName, &p.CreatedAt)
	return
}

func (c *platformAdminConnection) AdminListPayments(ctx context.Context, tenantID uuid.UUID) ([]entity.SubscriptionPayment, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+paymentColumns+` FROM subscription_payments
		WHERE tenant_id = $1 ORDER BY created_at, id`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.SubscriptionPayment{}
	for rows.Next() {
		p, err := scanPayment(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminInsertPayment(ctx context.Context, p entity.SubscriptionPayment) (entity.SubscriptionPayment, error) {
	// Hanya untuk rental (tenant platform tidak berlangganan).
	return scanPayment(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO subscription_payments
		(tenant_id, amount, months, plan, method, paid_at, note, period_start, period_end, prev_status, recorded_by, recorded_by_name, created_at)
		SELECT t.id, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13 FROM tenants t WHERE t.id = $1 AND t.kind = 'rental'
		RETURNING `+paymentColumns,
		p.TenantId, p.Amount, p.Months, p.Plan, p.Method, p.PaidAt, p.Note, p.PeriodStart, p.PeriodEnd, p.PrevStatus,
		p.RecordedBy, p.RecordedByName, p.CreatedAt))
}

func (c *platformAdminConnection) AdminDeletePayment(ctx context.Context, tenantID, id uuid.UUID) error {
	return affectedOne(conn(ctx, c.db).Exec(ctx, `DELETE FROM subscription_payments WHERE id = $1 AND tenant_id = $2`, id, tenantID))
}

func (c *platformAdminConnection) AdminUpdatePaymentReplay(ctx context.Context, p entity.SubscriptionPayment) error {
	return affectedOne(conn(ctx, c.db).Exec(ctx, `UPDATE subscription_payments SET period_start = $1, period_end = $2, prev_status = $3
		WHERE id = $4 AND tenant_id = $5`, p.PeriodStart, p.PeriodEnd, p.PrevStatus, p.Id, p.TenantId))
}

// ── Akun & perangkat rental ──────────────────────────────────────────────

// rentalUserWhere: akun milik rental (bukan tenant platform) yang belum dihapus.
const rentalUserWhere = `tenant_id = $1 AND deleted_at IS NULL
	AND EXISTS (SELECT 1 FROM tenants t WHERE t.id = users.tenant_id AND t.kind = 'rental')`

func (c *platformAdminConnection) AdminListTenantUsers(ctx context.Context, id uuid.UUID) ([]entity.User, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+userColumns+` FROM users WHERE `+rentalUserWhere+`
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

func (c *platformAdminConnection) AdminFindTenantUser(ctx context.Context, tenantID, userID uuid.UUID) (entity.User, error) {
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `SELECT `+userColumns+` FROM users WHERE `+rentalUserWhere+` AND id = $2`,
		tenantID, userID))
}

func (c *platformAdminConnection) AdminSetUserPassword(ctx context.Context, tenantID, userID uuid.UUID, hash string, mustChange bool) (entity.User, error) {
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `UPDATE users SET password_hash = $3, must_change_password = $4, updated_at = NOW()
		WHERE `+rentalUserWhere+` AND id = $2 RETURNING `+userColumns, tenantID, userID, hash, mustChange))
}

func (c *platformAdminConnection) AdminSetUserActive(ctx context.Context, tenantID, userID uuid.UUID, active bool) (entity.User, error) {
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `UPDATE users SET is_active = $3, updated_at = NOW()
		WHERE `+rentalUserWhere+` AND id = $2 RETURNING `+userColumns, tenantID, userID, active))
}

func (c *platformAdminConnection) AdminListTenantStations(ctx context.Context, tenantID uuid.UUID) ([]entity.AdminStation, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT s.id, s.code, s.name, s.console_type, s.is_active,
			COALESCE((SELECT se.status FROM sessions se WHERE se.tenant_id = s.tenant_id AND se.station_id = s.id
				AND se.status IN ('running', 'paused', 'ended') ORDER BY se.started_at DESC LIMIT 1), '')
		FROM stations s JOIN tenants t ON t.id = s.tenant_id AND t.kind = 'rental'
		WHERE s.tenant_id = $1 AND s.deleted_at IS NULL ORDER BY s.sort_order, s.code`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.AdminStation{}
	for rows.Next() {
		var s entity.AdminStation
		if err := rows.Scan(&s.Id, &s.Code, &s.Name, &s.ConsoleType, &s.IsActive, &s.SessionStatus); err != nil {
			return nil, err
		}
		out = append(out, s)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminListTenantDevices(ctx context.Context, tenantID uuid.UUID) ([]entity.AdminDevice, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT d.id, d.name, d.model, d.app_version, d.last_seen_at, COALESCE(st.name, '')
		FROM devices d JOIN tenants t ON t.id = d.tenant_id AND t.kind = 'rental'
		LEFT JOIN stations st ON st.id = d.station_id AND st.tenant_id = d.tenant_id
		WHERE d.tenant_id = $1 ORDER BY st.sort_order NULLS LAST, d.name`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.AdminDevice{}
	for rows.Next() {
		var d entity.AdminDevice
		if err := rows.Scan(&d.Id, &d.Name, &d.Model, &d.AppVersion, &d.LastSeenAt, &d.StationName); err != nil {
			return nil, err
		}
		out = append(out, d)
	}
	return out, rows.Err()
}

// ── Catatan internal ─────────────────────────────────────────────────────

const noteColumns = `id, tenant_id, body, author, author_id, created_at`

func scanNote(row pgx.Row) (n entity.TenantNote, err error) {
	err = row.Scan(&n.Id, &n.TenantId, &n.Body, &n.Author, &n.AuthorId, &n.CreatedAt)
	return
}

func (c *platformAdminConnection) AdminListNotes(ctx context.Context, tenantID uuid.UUID) ([]entity.TenantNote, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+noteColumns+` FROM tenant_notes WHERE tenant_id = $1
		ORDER BY created_at DESC, id`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.TenantNote{}
	for rows.Next() {
		n, err := scanNote(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, n)
	}
	return out, rows.Err()
}

func (c *platformAdminConnection) AdminInsertNote(ctx context.Context, n entity.TenantNote) (entity.TenantNote, error) {
	return scanNote(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO tenant_notes (tenant_id, body, author, author_id)
		SELECT t.id, $2, $3, $4 FROM tenants t WHERE t.id = $1 AND t.kind = 'rental' RETURNING `+noteColumns,
		n.TenantId, n.Body, n.Author, n.AuthorId))
}

func (c *platformAdminConnection) AdminDeleteNote(ctx context.Context, tenantID, id uuid.UUID) (entity.TenantNote, error) {
	return scanNote(conn(ctx, c.db).QueryRow(ctx, `DELETE FROM tenant_notes WHERE id = $1 AND tenant_id = $2 RETURNING `+noteColumns,
		id, tenantID))
}

// ── Log aktivitas ────────────────────────────────────────────────────────

func (c *platformAdminConnection) AdminInsertAudit(ctx context.Context, e entity.AuditEntry) error {
	detail := e.Detail
	if len(detail) == 0 {
		detail = json.RawMessage(`{}`)
	}
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO admin_audit_log (actor_id, actor_name, action, tenant_id, target, detail)
		VALUES ($1, $2, $3, $4, $5, $6)`, e.ActorId, e.ActorName, e.Action, e.TenantId, e.Target, []byte(detail))
	return err
}

func (c *platformAdminConnection) AdminListAudit(ctx context.Context, f AdminAuditFilter) ([]entity.AuditEntry, int64, error) {
	where := `($1::uuid IS NULL OR a.tenant_id = $1) AND ($2 = '' OR a.action = $2)
		AND ($3::timestamptz IS NULL OR a.created_at >= $3) AND ($4::timestamptz IS NULL OR a.created_at < $4)`
	var total int64
	if err := conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM admin_audit_log a WHERE `+where,
		f.TenantId, f.Action, f.From, f.To).Scan(&total); err != nil {
		return nil, 0, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT a.id, a.actor_id, a.actor_name, a.action, a.tenant_id, COALESCE(t.name, ''),
			a.target, a.detail, a.created_at
		FROM admin_audit_log a LEFT JOIN tenants t ON t.id = a.tenant_id
		WHERE `+where+` ORDER BY a.created_at DESC, a.id LIMIT $5 OFFSET $6`,
		f.TenantId, f.Action, f.From, f.To, f.Limit, (f.Page-1)*f.Limit)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()
	out := []entity.AuditEntry{}
	for rows.Next() {
		var e entity.AuditEntry
		var detail []byte
		if err := rows.Scan(&e.Id, &e.ActorId, &e.ActorName, &e.Action, &e.TenantId, &e.TenantName, &e.Target, &detail, &e.CreatedAt); err != nil {
			return nil, 0, err
		}
		e.Detail = detail
		out = append(out, e)
	}
	return out, total, rows.Err()
}
