package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// OutageRepository: detak server dan kejadian server mati. Detak dan
// TenantsWithRunningSessions bersifat global; sisanya disaring tenant di ctx.
type OutageRepository interface {
	LastBeat(ctx context.Context) (*time.Time, error)
	Beat(ctx context.Context, at time.Time) error
	// TenantsWithRunningSessions: rental (bukan mirror) yang punya sesi
	// berjalan, lintas tenant.
	TenantsWithRunningSessions(ctx context.Context) ([]uuid.UUID, error)

	Create(ctx context.Context, startedAt, endedAt time.Time) (entity.Outage, error)
	AddSession(ctx context.Context, outageID, sessionID uuid.UUID) error
	FindPending(ctx context.Context) ([]entity.Outage, error)
	FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Outage, error)
	FindSessions(ctx context.Context, outageIDs []uuid.UUID) (map[uuid.UUID][]entity.OutageSession, error)
	Resolve(ctx context.Context, id uuid.UUID, status, by string, at time.Time) (entity.Outage, error)
}

type outageConnection struct{ db *pgxpool.Pool }

func NewOutageRepository(db *pgxpool.Pool) OutageRepository { return &outageConnection{db: db} }

const outageColumns = `id, started_at, ended_at, status, resolved_by, resolved_at, created_at`

func scanOutage(row pgx.Row) (o entity.Outage, err error) {
	err = row.Scan(&o.Id, &o.StartedAt, &o.EndedAt, &o.Status, &o.ResolvedBy, &o.ResolvedAt, &o.CreatedAt)
	return
}

func (c *outageConnection) LastBeat(ctx context.Context) (*time.Time, error) {
	var at *time.Time
	err := conn(ctx, c.db).QueryRow(ctx, `SELECT beat_at FROM server_heartbeat WHERE id`).Scan(&at)
	if IsNoRows(err) {
		return nil, nil
	}
	return at, err
}

func (c *outageConnection) Beat(ctx context.Context, at time.Time) error {
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO server_heartbeat (id, beat_at) VALUES (TRUE, $1)
		ON CONFLICT (id) DO UPDATE SET beat_at = EXCLUDED.beat_at`, at)
	return err
}

func (c *outageConnection) TenantsWithRunningSessions(ctx context.Context) ([]uuid.UUID, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT DISTINCT tenant_id FROM sessions WHERE status='running'
		AND tenant_id NOT IN (SELECT id FROM tenants WHERE sync_mode='mirror')`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []uuid.UUID{}
	for rows.Next() {
		var id uuid.UUID
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		out = append(out, id)
	}
	return out, rows.Err()
}

func (c *outageConnection) Create(ctx context.Context, startedAt, endedAt time.Time) (entity.Outage, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Outage{}, err
	}
	return scanOutage(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO server_outages (tenant_id, started_at, ended_at)
		VALUES ($1,$2,$3) RETURNING `+outageColumns, tid, startedAt, endedAt))
}

func (c *outageConnection) AddSession(ctx context.Context, outageID, sessionID uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `INSERT INTO server_outage_sessions (outage_id, session_id, tenant_id)
		VALUES ($1,$2,$3) ON CONFLICT DO NOTHING`, outageID, sessionID, tid)
	return err
}

func (c *outageConnection) FindPending(ctx context.Context) ([]entity.Outage, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+outageColumns+` FROM server_outages
		WHERE tenant_id=$1 AND status='pending' ORDER BY started_at`, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Outage{}
	for rows.Next() {
		o, err := scanOutage(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, o)
	}
	return out, rows.Err()
}

func (c *outageConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Outage, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Outage{}, err
	}
	return scanOutage(conn(ctx, c.db).QueryRow(ctx, `SELECT `+outageColumns+` FROM server_outages
		WHERE id=$1 AND tenant_id=$2 FOR UPDATE`, id, tid))
}

func (c *outageConnection) FindSessions(ctx context.Context, outageIDs []uuid.UUID) (map[uuid.UUID][]entity.OutageSession, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID][]entity.OutageSession{}
	if len(outageIDs) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT os.outage_id, s.id, s.station_id, COALESCE(st.name, ''), s.billing_mode,
			s.customer_name, s.status, s.paused_at
		FROM server_outage_sessions os
		JOIN sessions s ON s.id = os.session_id AND s.tenant_id = os.tenant_id
		LEFT JOIN stations st ON st.id = s.station_id
		WHERE os.outage_id = ANY($1) AND os.tenant_id=$2
		ORDER BY st.name, s.started_at`, outageIDs, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var s entity.OutageSession
		if err := rows.Scan(&s.OutageId, &s.SessionId, &s.StationId, &s.StationName, &s.BillingMode,
			&s.CustomerName, &s.Status, &s.PausedAt); err != nil {
			return nil, err
		}
		out[s.OutageId] = append(out[s.OutageId], s)
	}
	return out, rows.Err()
}

func (c *outageConnection) Resolve(ctx context.Context, id uuid.UUID, status, by string, at time.Time) (entity.Outage, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Outage{}, err
	}
	return scanOutage(conn(ctx, c.db).QueryRow(ctx, `UPDATE server_outages SET status=$3, resolved_by=$4, resolved_at=$5
		WHERE id=$1 AND tenant_id=$2 RETURNING `+outageColumns, id, tid, status, by, at))
}
