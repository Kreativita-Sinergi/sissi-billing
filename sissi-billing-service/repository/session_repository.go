package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const sessionColumns = `id, number, station_id, rate_plan_id, package_id, package_name, billing_mode, status, customer_name,
	price_per_hour, min_minutes, rounding_minutes, booked_minutes, booked_amount, rental_amount, started_at, ends_at, ended_at,
	paused_at, paused_seconds, warned_at, note, created_by, member_id, created_at, updated_at, member_minutes, member_minutes_returned,
	prepaid, rental_paid`

// SessionRepository: sesi beserta jeda, kejadian, dan pesanan F&B-nya.
// Semua method disaring tenant di ctx kecuali TenantsWithRunningPackages.
type SessionRepository interface {
	Create(context.Context, entity.Session) (entity.Session, error)
	// Save menulis ulang semua kolom yang bisa berubah selama sesi berjalan.
	Save(context.Context, entity.Session) (entity.Session, error)
	MarkWarned(context.Context, uuid.UUID) (bool, error)
	FindById(context.Context, uuid.UUID) (entity.Session, error)
	FindForUpdate(context.Context, uuid.UUID) (entity.Session, error)
	FindActiveByStation(context.Context, uuid.UUID) (entity.Session, error)
	FindActive(context.Context) ([]entity.Session, error)
	FindHistory(ctx context.Context, from, to time.Time, limit int) ([]entity.Session, error)
	// TenantsWithRunningPackages: tenant yang punya sesi paket berjalan,
	// lintas tenant, untuk scheduler. Satu-satunya method tanpa saringan
	// tenant.
	TenantsWithRunningPackages(ctx context.Context) ([]uuid.UUID, error)

	AddPause(ctx context.Context, sessionID uuid.UUID, at time.Time) error
	// ResumePause menutup jeda yang masih terbuka.
	ResumePause(ctx context.Context, sessionID uuid.UUID, at time.Time) error
	// DeleteOpenPause menghapus jeda yang masih terbuka, seolah tidak pernah
	// dijeda (dipakai saat waktu server mati tetap dihitung).
	DeleteOpenPause(ctx context.Context, sessionID uuid.UUID) error
	FindPauses(context.Context, []uuid.UUID) (map[uuid.UUID][]entity.SessionPause, error)

	AddEvent(context.Context, entity.SessionEvent) error
	FindEvents(context.Context, uuid.UUID) ([]entity.SessionEvent, error)
	FindRecentEvents(ctx context.Context, limit int) ([]entity.SessionEvent, error)

	AddOrder(context.Context, entity.SessionOrder) (entity.SessionOrder, error)
	FindOrder(context.Context, uuid.UUID) (entity.SessionOrder, error)
	DeleteOrder(context.Context, uuid.UUID) error
	FindOrders(context.Context, uuid.UUID) ([]entity.SessionOrder, error)
	FindOrdersBySessions(context.Context, []uuid.UUID) (map[uuid.UUID][]entity.SessionOrder, error)
	// MarkOrdersPaid menandai pesanan sudah dibayar oleh transaksi [trxID].
	MarkOrdersPaid(ctx context.Context, orderIDs []uuid.UUID, trxID uuid.UUID) error
}

type sessionConnection struct{ db *pgxpool.Pool }

func NewSessionRepository(db *pgxpool.Pool) SessionRepository { return &sessionConnection{db: db} }

func scanSession(row pgx.Row) (s entity.Session, err error) {
	err = row.Scan(&s.Id, &s.Number, &s.StationId, &s.RatePlanId, &s.PackageId, &s.PackageName, &s.BillingMode, &s.Status,
		&s.CustomerName, &s.PricePerHour, &s.MinMinutes, &s.RoundingMinutes, &s.BookedMinutes, &s.BookedAmount, &s.RentalAmount,
		&s.StartedAt, &s.EndsAt, &s.EndedAt, &s.PausedAt, &s.PausedSeconds, &s.WarnedAt, &s.Note, &s.CreatedBy, &s.MemberId, &s.CreatedAt, &s.UpdatedAt,
		&s.MemberMinutes, &s.MemberMinutesReturned, &s.Prepaid, &s.RentalPaid)
	return
}

func collectSessions(rows pgx.Rows, err error) ([]entity.Session, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Session{}
	for rows.Next() {
		s, err := scanSession(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, s)
	}
	return out, rows.Err()
}

func (c *sessionConnection) Create(ctx context.Context, s entity.Session) (entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Session{}, err
	}
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO sessions (tenant_id, number, station_id, rate_plan_id, package_id, package_name,
		billing_mode, status, customer_name, price_per_hour, min_minutes, rounding_minutes, booked_minutes, booked_amount,
		started_at, ends_at, note, created_by, member_id, member_minutes, prepaid)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21) RETURNING `+sessionColumns,
		tid, s.Number, s.StationId, s.RatePlanId, s.PackageId, s.PackageName, s.BillingMode, s.Status, s.CustomerName, s.PricePerHour,
		s.MinMinutes, s.RoundingMinutes, s.BookedMinutes, s.BookedAmount, s.StartedAt, s.EndsAt, s.Note, s.CreatedBy, s.MemberId, s.MemberMinutes,
		s.Prepaid))
}

func (c *sessionConnection) Save(ctx context.Context, s entity.Session) (entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Session{}, err
	}
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `UPDATE sessions SET station_id=$1, package_id=$2, package_name=$3, status=$4,
		customer_name=$5, booked_minutes=$6, booked_amount=$7, rental_amount=$8, ends_at=$9, ended_at=$10, paused_at=$11,
		paused_seconds=$12, warned_at=$13, note=$14, member_id=$15, member_minutes=$18, member_minutes_returned=$19, prepaid=$20, rental_paid=$21, updated_at=NOW() WHERE id=$16 AND tenant_id=$17 RETURNING `+sessionColumns,
		s.StationId, s.PackageId, s.PackageName, s.Status, s.CustomerName, s.BookedMinutes, s.BookedAmount, s.RentalAmount,
		s.EndsAt, s.EndedAt, s.PausedAt, s.PausedSeconds, s.WarnedAt, s.Note, s.MemberId, s.Id, tid, s.MemberMinutes, s.MemberMinutesReturned,
		s.Prepaid, s.RentalPaid))
}

func (c *sessionConnection) MarkWarned(ctx context.Context, id uuid.UUID) (bool, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return false, err
	}
	tag, err := conn(ctx, c.db).Exec(ctx, `UPDATE sessions SET warned_at=NOW()
		WHERE id=$1 AND tenant_id=$2 AND warned_at IS NULL AND status='running'`, id, tid)
	return tag.RowsAffected() == 1, err
}

func (c *sessionConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Session{}, err
	}
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *sessionConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Session{}, err
	}
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE id=$1 AND tenant_id=$2 FOR UPDATE`, id, tid))
}

func (c *sessionConnection) FindActiveByStation(ctx context.Context, stationID uuid.UUID) (entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Session{}, err
	}
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE station_id=$1 AND tenant_id=$2 AND status IN ('running','paused','ended')`, stationID, tid))
}

func (c *sessionConnection) FindActive(ctx context.Context) ([]entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return collectSessions(conn(ctx, c.db).Query(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE tenant_id=$1 AND status IN ('running','paused','ended')`, tid))
}

func (c *sessionConnection) FindHistory(ctx context.Context, from, to time.Time, limit int) ([]entity.Session, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return collectSessions(conn(ctx, c.db).Query(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE tenant_id=$4 AND started_at >= $1 AND started_at < $2 ORDER BY started_at DESC LIMIT $3`, from, to, limit, tid))
}

func (c *sessionConnection) TenantsWithRunningPackages(ctx context.Context) ([]uuid.UUID, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT DISTINCT tenant_id FROM sessions
		WHERE status='running' AND billing_mode='package'
		AND tenant_id NOT IN (SELECT id FROM tenants WHERE sync_mode='mirror')`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []uuid.UUID
	for rows.Next() {
		var id uuid.UUID
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		out = append(out, id)
	}
	return out, rows.Err()
}

const eventColumns = `e.id, e.session_id, e.station_id, COALESCE(s.name, ''), e.type, e.message, e.user_name, e.created_at`

func collectEvents(rows pgx.Rows, err error) ([]entity.SessionEvent, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.SessionEvent{}
	for rows.Next() {
		var e entity.SessionEvent
		if err := rows.Scan(&e.Id, &e.SessionId, &e.StationId, &e.StationName, &e.Type, &e.Message, &e.UserName, &e.CreatedAt); err != nil {
			return nil, err
		}
		out = append(out, e)
	}
	return out, rows.Err()
}

func (c *sessionConnection) AddEvent(ctx context.Context, e entity.SessionEvent) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `INSERT INTO session_events (tenant_id, session_id, station_id, type, message, user_name)
		VALUES ($1,$2,$3,$4,$5,$6)`, tid, e.SessionId, e.StationId, e.Type, e.Message, e.UserName)
	return err
}

func (c *sessionConnection) FindEvents(ctx context.Context, sessionID uuid.UUID) ([]entity.SessionEvent, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return collectEvents(conn(ctx, c.db).Query(ctx, `SELECT `+eventColumns+` FROM session_events e
		LEFT JOIN stations s ON s.id = e.station_id AND s.tenant_id = e.tenant_id
		WHERE e.session_id=$1 AND e.tenant_id=$2 ORDER BY e.created_at`, sessionID, tid))
}

func (c *sessionConnection) FindRecentEvents(ctx context.Context, limit int) ([]entity.SessionEvent, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return collectEvents(conn(ctx, c.db).Query(ctx, `SELECT `+eventColumns+` FROM session_events e
		LEFT JOIN stations s ON s.id = e.station_id AND s.tenant_id = e.tenant_id
		WHERE e.tenant_id=$2 ORDER BY e.created_at DESC LIMIT $1`, limit, tid))
}

const orderColumns = `id, session_id, product_id, product_name, price, qty, note, is_combo, created_at, transaction_id`

func scanOrder(row pgx.Row) (o entity.SessionOrder, err error) {
	err = row.Scan(&o.Id, &o.SessionId, &o.ProductId, &o.ProductName, &o.Price, &o.Qty, &o.Note, &o.IsCombo, &o.CreatedAt, &o.TransactionId)
	return
}

func (c *sessionConnection) AddOrder(ctx context.Context, o entity.SessionOrder) (entity.SessionOrder, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.SessionOrder{}, err
	}
	return scanOrder(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO session_orders (tenant_id, session_id, product_id, product_name, price, qty, note, is_combo)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING `+orderColumns, tid, o.SessionId, o.ProductId, o.ProductName, o.Price, o.Qty, o.Note, o.IsCombo))
}

func (c *sessionConnection) FindOrder(ctx context.Context, id uuid.UUID) (entity.SessionOrder, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.SessionOrder{}, err
	}
	return scanOrder(conn(ctx, c.db).QueryRow(ctx, `SELECT `+orderColumns+` FROM session_orders WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *sessionConnection) DeleteOrder(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `DELETE FROM session_orders WHERE id=$1 AND tenant_id=$2`, id, tid)
	return err
}

func (c *sessionConnection) FindOrders(ctx context.Context, sessionID uuid.UUID) ([]entity.SessionOrder, error) {
	m, err := c.FindOrdersBySessions(ctx, []uuid.UUID{sessionID})
	return m[sessionID], err
}

func (c *sessionConnection) FindOrdersBySessions(ctx context.Context, ids []uuid.UUID) (map[uuid.UUID][]entity.SessionOrder, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID][]entity.SessionOrder{}
	if len(ids) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+orderColumns+` FROM session_orders
		WHERE session_id = ANY($1) AND tenant_id=$2 ORDER BY created_at`, ids, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		o, err := scanOrder(rows)
		if err != nil {
			return nil, err
		}
		out[o.SessionId] = append(out[o.SessionId], o)
	}
	return out, rows.Err()
}

func (c *sessionConnection) MarkOrdersPaid(ctx context.Context, orderIDs []uuid.UUID, trxID uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil || len(orderIDs) == 0 {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE session_orders SET transaction_id=$1
		WHERE id = ANY($2) AND tenant_id=$3 AND transaction_id IS NULL`, trxID, orderIDs, tid)
	return err
}

func (c *sessionConnection) AddPause(ctx context.Context, sessionID uuid.UUID, at time.Time) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `INSERT INTO session_pauses (tenant_id, session_id, paused_at) VALUES ($1,$2,$3)`, tid, sessionID, at)
	return err
}

func (c *sessionConnection) ResumePause(ctx context.Context, sessionID uuid.UUID, at time.Time) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE session_pauses SET resumed_at=$2
		WHERE session_id=$1 AND tenant_id=$3 AND resumed_at IS NULL`, sessionID, at, tid)
	return err
}

func (c *sessionConnection) DeleteOpenPause(ctx context.Context, sessionID uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `DELETE FROM session_pauses
		WHERE session_id=$1 AND tenant_id=$2 AND resumed_at IS NULL`, sessionID, tid)
	return err
}

func (c *sessionConnection) FindPauses(ctx context.Context, ids []uuid.UUID) (map[uuid.UUID][]entity.SessionPause, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID][]entity.SessionPause{}
	if len(ids) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT session_id, paused_at, resumed_at FROM session_pauses
		WHERE session_id = ANY($1) AND tenant_id=$2 ORDER BY paused_at`, ids, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var p entity.SessionPause
		if err := rows.Scan(&p.SessionId, &p.PausedAt, &p.ResumedAt); err != nil {
			return nil, err
		}
		out[p.SessionId] = append(out[p.SessionId], p)
	}
	return out, rows.Err()
}
