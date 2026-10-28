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
	paused_at, paused_seconds, warned_at, note, created_by, member_id, created_at, updated_at`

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

	AddPause(ctx context.Context, sessionID uuid.UUID, at time.Time) error
	// ResumePause menutup jeda yang masih terbuka.
	ResumePause(ctx context.Context, sessionID uuid.UUID, at time.Time) error
	FindPauses(context.Context, []uuid.UUID) (map[uuid.UUID][]entity.SessionPause, error)

	AddEvent(context.Context, entity.SessionEvent) error
	FindEvents(context.Context, uuid.UUID) ([]entity.SessionEvent, error)
	FindRecentEvents(ctx context.Context, limit int) ([]entity.SessionEvent, error)

	AddOrder(context.Context, entity.SessionOrder) (entity.SessionOrder, error)
	FindOrder(context.Context, uuid.UUID) (entity.SessionOrder, error)
	DeleteOrder(context.Context, uuid.UUID) error
	FindOrders(context.Context, uuid.UUID) ([]entity.SessionOrder, error)
	FindOrdersBySessions(context.Context, []uuid.UUID) (map[uuid.UUID][]entity.SessionOrder, error)
}

type sessionConnection struct{ db *pgxpool.Pool }

func NewSessionRepository(db *pgxpool.Pool) SessionRepository { return &sessionConnection{db: db} }

func scanSession(row pgx.Row) (s entity.Session, err error) {
	err = row.Scan(&s.Id, &s.Number, &s.StationId, &s.RatePlanId, &s.PackageId, &s.PackageName, &s.BillingMode, &s.Status,
		&s.CustomerName, &s.PricePerHour, &s.MinMinutes, &s.RoundingMinutes, &s.BookedMinutes, &s.BookedAmount, &s.RentalAmount,
		&s.StartedAt, &s.EndsAt, &s.EndedAt, &s.PausedAt, &s.PausedSeconds, &s.WarnedAt, &s.Note, &s.CreatedBy, &s.MemberId, &s.CreatedAt, &s.UpdatedAt)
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
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO sessions (number, station_id, rate_plan_id, package_id, package_name,
		billing_mode, status, customer_name, price_per_hour, min_minutes, rounding_minutes, booked_minutes, booked_amount,
		started_at, ends_at, note, created_by, member_id)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18) RETURNING `+sessionColumns,
		s.Number, s.StationId, s.RatePlanId, s.PackageId, s.PackageName, s.BillingMode, s.Status, s.CustomerName, s.PricePerHour,
		s.MinMinutes, s.RoundingMinutes, s.BookedMinutes, s.BookedAmount, s.StartedAt, s.EndsAt, s.Note, s.CreatedBy, s.MemberId))
}

func (c *sessionConnection) Save(ctx context.Context, s entity.Session) (entity.Session, error) {
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `UPDATE sessions SET station_id=$1, package_id=$2, package_name=$3, status=$4,
		customer_name=$5, booked_minutes=$6, booked_amount=$7, rental_amount=$8, ends_at=$9, ended_at=$10, paused_at=$11,
		paused_seconds=$12, warned_at=$13, note=$14, member_id=$15, updated_at=NOW() WHERE id=$16 RETURNING `+sessionColumns,
		s.StationId, s.PackageId, s.PackageName, s.Status, s.CustomerName, s.BookedMinutes, s.BookedAmount, s.RentalAmount,
		s.EndsAt, s.EndedAt, s.PausedAt, s.PausedSeconds, s.WarnedAt, s.Note, s.MemberId, s.Id))
}

func (c *sessionConnection) MarkWarned(ctx context.Context, id uuid.UUID) (bool, error) {
	tag, err := conn(ctx, c.db).Exec(ctx, `UPDATE sessions SET warned_at=NOW()
		WHERE id=$1 AND warned_at IS NULL AND status='running'`, id)
	return tag.RowsAffected() == 1, err
}

func (c *sessionConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Session, error) {
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions WHERE id=$1`, id))
}

func (c *sessionConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Session, error) {
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions WHERE id=$1 FOR UPDATE`, id))
}

func (c *sessionConnection) FindActiveByStation(ctx context.Context, stationID uuid.UUID) (entity.Session, error) {
	return scanSession(conn(ctx, c.db).QueryRow(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE station_id=$1 AND status IN ('running','paused','ended')`, stationID))
}

func (c *sessionConnection) FindActive(ctx context.Context) ([]entity.Session, error) {
	return collectSessions(conn(ctx, c.db).Query(ctx, `SELECT `+sessionColumns+` FROM sessions WHERE status IN ('running','paused','ended')`))
}

func (c *sessionConnection) FindHistory(ctx context.Context, from, to time.Time, limit int) ([]entity.Session, error) {
	return collectSessions(conn(ctx, c.db).Query(ctx, `SELECT `+sessionColumns+` FROM sessions
		WHERE started_at >= $1 AND started_at < $2 ORDER BY started_at DESC LIMIT $3`, from, to, limit))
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
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO session_events (session_id, station_id, type, message, user_name)
		VALUES ($1,$2,$3,$4,$5)`, e.SessionId, e.StationId, e.Type, e.Message, e.UserName)
	return err
}

func (c *sessionConnection) FindEvents(ctx context.Context, sessionID uuid.UUID) ([]entity.SessionEvent, error) {
	return collectEvents(conn(ctx, c.db).Query(ctx, `SELECT `+eventColumns+` FROM session_events e
		LEFT JOIN stations s ON s.id = e.station_id WHERE e.session_id=$1 ORDER BY e.created_at`, sessionID))
}

func (c *sessionConnection) FindRecentEvents(ctx context.Context, limit int) ([]entity.SessionEvent, error) {
	return collectEvents(conn(ctx, c.db).Query(ctx, `SELECT `+eventColumns+` FROM session_events e
		LEFT JOIN stations s ON s.id = e.station_id ORDER BY e.created_at DESC LIMIT $1`, limit))
}

const orderColumns = `id, session_id, product_id, product_name, price, qty, created_at`

func scanOrder(row pgx.Row) (o entity.SessionOrder, err error) {
	err = row.Scan(&o.Id, &o.SessionId, &o.ProductId, &o.ProductName, &o.Price, &o.Qty, &o.CreatedAt)
	return
}

func (c *sessionConnection) AddOrder(ctx context.Context, o entity.SessionOrder) (entity.SessionOrder, error) {
	return scanOrder(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO session_orders (session_id, product_id, product_name, price, qty)
		VALUES ($1,$2,$3,$4,$5) RETURNING `+orderColumns, o.SessionId, o.ProductId, o.ProductName, o.Price, o.Qty))
}

func (c *sessionConnection) FindOrder(ctx context.Context, id uuid.UUID) (entity.SessionOrder, error) {
	return scanOrder(conn(ctx, c.db).QueryRow(ctx, `SELECT `+orderColumns+` FROM session_orders WHERE id=$1`, id))
}

func (c *sessionConnection) DeleteOrder(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `DELETE FROM session_orders WHERE id=$1`, id)
	return err
}

func (c *sessionConnection) FindOrders(ctx context.Context, sessionID uuid.UUID) ([]entity.SessionOrder, error) {
	m, err := c.FindOrdersBySessions(ctx, []uuid.UUID{sessionID})
	return m[sessionID], err
}

func (c *sessionConnection) FindOrdersBySessions(ctx context.Context, ids []uuid.UUID) (map[uuid.UUID][]entity.SessionOrder, error) {
	out := map[uuid.UUID][]entity.SessionOrder{}
	if len(ids) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+orderColumns+` FROM session_orders WHERE session_id = ANY($1) ORDER BY created_at`, ids)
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

func (c *sessionConnection) AddPause(ctx context.Context, sessionID uuid.UUID, at time.Time) error {
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO session_pauses (session_id, paused_at) VALUES ($1,$2)`, sessionID, at)
	return err
}

func (c *sessionConnection) ResumePause(ctx context.Context, sessionID uuid.UUID, at time.Time) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE session_pauses SET resumed_at=$2 WHERE session_id=$1 AND resumed_at IS NULL`, sessionID, at)
	return err
}

func (c *sessionConnection) FindPauses(ctx context.Context, ids []uuid.UUID) (map[uuid.UUID][]entity.SessionPause, error) {
	out := map[uuid.UUID][]entity.SessionPause{}
	if len(ids) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT session_id, paused_at, resumed_at FROM session_pauses
		WHERE session_id = ANY($1) ORDER BY paused_at`, ids)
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
