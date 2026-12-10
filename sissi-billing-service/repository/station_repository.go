package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const stationColumns = `id, code, name, kind, console_type, rate_plan_id, sort_order, is_active, note,
	iot_enabled, iot_provider, iot_endpoint, iot_device_id, iot_token, iot_auto_on, iot_auto_off, iot_off_delay_sec,
	created_at, updated_at`

// StationRepository: semua method disaring tenant di ctx.
type StationRepository interface {
	Create(context.Context, entity.Station) (entity.Station, error)
	Update(context.Context, entity.Station) (entity.Station, error)
	Delete(context.Context, uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.Station, error)
	FindByCode(context.Context, string) (entity.Station, error)
	FindAll(context.Context) ([]entity.Station, error)
}

type stationConnection struct{ db *pgxpool.Pool }

func NewStationRepository(db *pgxpool.Pool) StationRepository { return &stationConnection{db: db} }

func scanStation(row pgx.Row) (s entity.Station, err error) {
	err = row.Scan(&s.Id, &s.Code, &s.Name, &s.Kind, &s.ConsoleType, &s.RatePlanId, &s.SortOrder, &s.IsActive, &s.Note,
		&s.IotEnabled, &s.IotProvider, &s.IotEndpoint, &s.IotDeviceId, &s.IotToken, &s.IotAutoOn, &s.IotAutoOff, &s.IotOffDelaySec,
		&s.CreatedAt, &s.UpdatedAt)
	return
}

func (c *stationConnection) Create(ctx context.Context, s entity.Station) (entity.Station, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Station{}, err
	}
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO stations (
		tenant_id, code, name, console_type, rate_plan_id, sort_order, is_active, note, kind,
		iot_enabled, iot_provider, iot_endpoint, iot_device_id, iot_token, iot_auto_on, iot_auto_off, iot_off_delay_sec)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17) RETURNING `+stationColumns,
		tid, s.Code, s.Name, s.ConsoleType, s.RatePlanId, s.SortOrder, s.IsActive, s.Note, s.Kind,
		s.IotEnabled, s.IotProvider, s.IotEndpoint, s.IotDeviceId, s.IotToken, s.IotAutoOn, s.IotAutoOff, s.IotOffDelaySec))
}

func (c *stationConnection) Update(ctx context.Context, s entity.Station) (entity.Station, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Station{}, err
	}
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `UPDATE stations SET code=$1, name=$2, console_type=$3, rate_plan_id=$4,
		sort_order=$5, is_active=$6, note=$7, kind=$10,
		iot_enabled=$11, iot_provider=$12, iot_endpoint=$13, iot_device_id=$14, iot_token=$15,
		iot_auto_on=$16, iot_auto_off=$17, iot_off_delay_sec=$18,
		updated_at=NOW() WHERE id=$8 AND tenant_id=$9 AND deleted_at IS NULL RETURNING `+stationColumns,
		s.Code, s.Name, s.ConsoleType, s.RatePlanId, s.SortOrder, s.IsActive, s.Note, s.Id, tid, s.Kind,
		s.IotEnabled, s.IotProvider, s.IotEndpoint, s.IotDeviceId, s.IotToken, s.IotAutoOn, s.IotAutoOff, s.IotOffDelaySec))
}

// Delete menghapus (lunak) stasiun. TV yang terpasang harus sudah dilepas
// service (lihat StationService.Delete) supaya mendapat kode pairing baru.
func (c *stationConnection) Delete(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE stations SET deleted_at=NOW(), is_active=FALSE WHERE id=$1 AND tenant_id=$2`, id, tid)
	return err
}

func (c *stationConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Station, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Station{}, err
	}
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `SELECT `+stationColumns+` FROM stations
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *stationConnection) FindByCode(ctx context.Context, code string) (entity.Station, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Station{}, err
	}
	return scanStation(conn(ctx, c.db).QueryRow(ctx, `SELECT `+stationColumns+` FROM stations
		WHERE LOWER(code)=LOWER($1) AND tenant_id=$2 AND deleted_at IS NULL`, code, tid))
}

func (c *stationConnection) FindAll(ctx context.Context) ([]entity.Station, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+stationColumns+` FROM stations WHERE tenant_id=$1 AND deleted_at IS NULL
		ORDER BY sort_order, code`, tid)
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
