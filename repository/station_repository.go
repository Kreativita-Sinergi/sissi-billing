package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const stationColumns = `id, code, name, console_type, rate_plan_id, sort_order, is_active, note, created_at, updated_at`

type StationRepository interface {
	Create(context.Context, entity.Station) (entity.Station, error)
	Update(context.Context, entity.Station) (entity.Station, error)
	Delete(context.Context, uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.Station, error)
	FindAll(context.Context) ([]entity.Station, error)
}

type stationConnection struct{ db *pgxpool.Pool }

func NewStationRepository(db *pgxpool.Pool) StationRepository { return &stationConnection{db: db} }

func scanStation(row pgx.Row) (s entity.Station, err error) {
	err = row.Scan(&s.Id, &s.Code, &s.Name, &s.ConsoleType, &s.RatePlanId, &s.SortOrder, &s.IsActive, &s.Note, &s.CreatedAt, &s.UpdatedAt)
	return
}

func (c *stationConnection) Create(ctx context.Context, s entity.Station) (entity.Station, error) {
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO stations (code, name, console_type, rate_plan_id, sort_order, is_active, note)
		VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING `+stationColumns, s.Code, s.Name, s.ConsoleType, s.RatePlanId, s.SortOrder, s.IsActive, s.Note))
}

func (c *stationConnection) Update(ctx context.Context, s entity.Station) (entity.Station, error) {
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `UPDATE stations SET code=$1, name=$2, console_type=$3, rate_plan_id=$4,
		sort_order=$5, is_active=$6, note=$7, updated_at=NOW() WHERE id=$8 AND deleted_at IS NULL RETURNING `+stationColumns,
		s.Code, s.Name, s.ConsoleType, s.RatePlanId, s.SortOrder, s.IsActive, s.Note, s.Id))
}

func (c *stationConnection) Delete(ctx context.Context, id uuid.UUID) error {
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `UPDATE devices SET station_id=NULL WHERE station_id=$1`, id); err != nil {
		return err
	}
	_, err := db.Exec(ctx, `UPDATE stations SET deleted_at=NOW(), is_active=FALSE WHERE id=$1`, id)
	return err
}

func (c *stationConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Station, error) {
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `SELECT `+stationColumns+` FROM stations WHERE id=$1 AND deleted_at IS NULL`, id))
}

func (c *stationConnection) FindAll(ctx context.Context) ([]entity.Station, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+stationColumns+` FROM stations WHERE deleted_at IS NULL ORDER BY sort_order, code`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Station{}
	for rows.Next() {
		s, err := scanStation(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, s)
	}
	return out, rows.Err()
}
