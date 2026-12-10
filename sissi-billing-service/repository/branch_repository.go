package repository

import (
	"context"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
)

// BranchMetrics adalah ringkasan operasional satu cabang rental dalam grup pemilik.
type BranchMetrics struct {
	TenantId          uuid.UUID
	Name              string
	Slug              string
	Status            string
	StationsTotal     int
	StationsBusy      int
	StationsEnded     int
	SessionsToday     int64
	RevenueToday      int64
	TransactionsToday int64
	Revenue30d        int64
	Sessions30d       int64
}

// BranchRepository menangani grup multi-cabang pemilik dan ringkasan lintas cabang
// dalam grup yang sama.
type BranchRepository interface {
	GroupName(ctx context.Context, groupID uuid.UUID) (string, error)
	CreateGroup(ctx context.Context, name string) (uuid.UUID, error)
	AssignGroup(ctx context.Context, tenantID, groupID uuid.UUID) error
	MergeGroups(ctx context.Context, fromGroupID, toGroupID uuid.UUID) error
	MetricsForGroup(ctx context.Context, groupID *uuid.UUID, selfTenantID uuid.UUID, todayStart, tomorrowStart, since30d time.Time) ([]BranchMetrics, error)
}

type branchConnection struct{ db *pgxpool.Pool }

func NewBranchRepository(db *pgxpool.Pool) BranchRepository { return &branchConnection{db: db} }

func (c *branchConnection) GroupName(ctx context.Context, groupID uuid.UUID) (name string, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT name FROM tenant_groups WHERE id=$1`, groupID).Scan(&name)
	return
}

func (c *branchConnection) CreateGroup(ctx context.Context, name string) (id uuid.UUID, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `INSERT INTO tenant_groups (name) VALUES ($1) RETURNING id`, name).Scan(&id)
	return
}

func (c *branchConnection) AssignGroup(ctx context.Context, tenantID, groupID uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE tenants SET branch_group_id=$1, updated_at=NOW() WHERE id=$2`, groupID, tenantID)
	return err
}

func (c *branchConnection) MergeGroups(ctx context.Context, fromGroupID, toGroupID uuid.UUID) error {
	if fromGroupID == toGroupID {
		return nil
	}
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `UPDATE tenants SET branch_group_id=$1, updated_at=NOW() WHERE branch_group_id=$2`, toGroupID, fromGroupID); err != nil {
		return err
	}
	_, err := db.Exec(ctx, `DELETE FROM tenant_groups WHERE id=$1`, fromGroupID)
	return err
}

func (c *branchConnection) MetricsForGroup(ctx context.Context, groupID *uuid.UUID, selfTenantID uuid.UUID, todayStart, tomorrowStart, since30d time.Time) ([]BranchMetrics, error) {
	where := `t.id = $1`
	arg := any(selfTenantID)
	if groupID != nil {
		where = `t.branch_group_id = $1`
		arg = *groupID
	}
	rows, err := conn(ctx, c.db).Query(ctx, `
		SELECT
			t.id, t.name, COALESCE(t.slug, ''), t.status,
			COALESCE((SELECT COUNT(*) FROM stations st WHERE st.tenant_id = t.id AND st.deleted_at IS NULL AND st.is_active), 0)::int,
			COALESCE((SELECT COUNT(*) FROM sessions se WHERE se.tenant_id = t.id AND se.status IN ('running','paused')), 0)::int,
			COALESCE((SELECT COUNT(*) FROM sessions se WHERE se.tenant_id = t.id AND se.status = 'ended'), 0)::int,
			COALESCE((SELECT COUNT(*) FROM sessions se WHERE se.tenant_id = t.id AND se.started_at >= $2 AND se.started_at < $3 AND se.status <> 'cancelled'), 0),
			COALESCE((SELECT SUM(tr.total) FROM transactions tr WHERE tr.tenant_id = t.id AND tr.status = 'paid' AND tr.created_at >= $2 AND tr.created_at < $3), 0),
			COALESCE((SELECT COUNT(*) FROM transactions tr WHERE tr.tenant_id = t.id AND tr.status = 'paid' AND tr.created_at >= $2 AND tr.created_at < $3), 0),
			COALESCE((SELECT SUM(tr.total) FROM transactions tr WHERE tr.tenant_id = t.id AND tr.status = 'paid' AND tr.created_at >= $4 AND tr.created_at < $3), 0),
			COALESCE((SELECT COUNT(*) FROM sessions se WHERE se.tenant_id = t.id AND se.started_at >= $4 AND se.started_at < $3 AND se.status <> 'cancelled'), 0)
		FROM tenants t
		WHERE `+where+` AND t.kind = 'rental'
		ORDER BY t.created_at, t.name`, arg, todayStart, tomorrowStart, since30d)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []BranchMetrics{}
	for rows.Next() {
		var m BranchMetrics
		if err := rows.Scan(
			&m.TenantId, &m.Name, &m.Slug, &m.Status,
			&m.StationsTotal, &m.StationsBusy, &m.StationsEnded,
			&m.SessionsToday, &m.RevenueToday, &m.TransactionsToday,
			&m.Revenue30d, &m.Sessions30d,
		); err != nil {
			return nil, err
		}
		out = append(out, m)
	}
	return out, rows.Err()
}
