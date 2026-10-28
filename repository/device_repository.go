package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const deviceColumns = `id, name, token_hash, pair_code, station_id, model, app_version, ip_address, hdmi_inputs, hdmi_input_id, last_seen_at, paired_at, created_at, updated_at`

type DeviceRepository interface {
	Create(context.Context, entity.Device) (entity.Device, error)
	FindById(context.Context, uuid.UUID) (entity.Device, error)
	FindByTokenHash(context.Context, string) (entity.Device, error)
	FindByPairCode(context.Context, string) (entity.Device, error)
	FindByStation(context.Context, uuid.UUID) (entity.Device, error)
	FindAll(context.Context) ([]entity.Device, error)
	Pair(ctx context.Context, id, stationID uuid.UUID, name string) (entity.Device, error)
	Update(ctx context.Context, id uuid.UUID, name string, stationID *uuid.UUID) (entity.Device, error)
	// Unpair melepas perangkat dari stasiun dan memberinya kode pairing baru.
	Unpair(ctx context.Context, id uuid.UUID, pairCode string) (entity.Device, error)
	Delete(context.Context, uuid.UUID) error
	Touch(ctx context.Context, id uuid.UUID, ip, model, appVersion string) error
	SetHdmiInputs(ctx context.Context, id uuid.UUID, inputs []entity.HdmiInput) (entity.Device, error)
	SetHdmiInput(ctx context.Context, id uuid.UUID, inputID string) (entity.Device, error)

	CreateCall(context.Context, entity.DeviceCall) (entity.DeviceCall, error)
	FindCall(context.Context, uuid.UUID) (entity.DeviceCall, error)
	FindCalls(ctx context.Context, status string, limit int) ([]entity.DeviceCall, error)
	CountOpenCalls(context.Context) (int64, error)
	CloseCall(ctx context.Context, id uuid.UUID, by string) (entity.DeviceCall, error)
}

type deviceConnection struct{ db *pgxpool.Pool }

func NewDeviceRepository(db *pgxpool.Pool) DeviceRepository { return &deviceConnection{db: db} }

func scanDevice(row pgx.Row) (d entity.Device, err error) {
	err = row.Scan(&d.Id, &d.Name, &d.TokenHash, &d.PairCode, &d.StationId, &d.Model, &d.AppVersion, &d.IpAddress,
		&d.HdmiInputs, &d.HdmiInputId, &d.LastSeenAt, &d.PairedAt, &d.CreatedAt, &d.UpdatedAt)
	if d.HdmiInputs == nil {
		d.HdmiInputs = []entity.HdmiInput{}
	}
	return
}

func (c *deviceConnection) Create(ctx context.Context, d entity.Device) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO devices (name, token_hash, pair_code, model, app_version, ip_address, last_seen_at)
		VALUES ($1,$2,$3,$4,$5,$6,NOW()) RETURNING `+deviceColumns, d.Name, d.TokenHash, d.PairCode, d.Model, d.AppVersion, d.IpAddress))
}

func (c *deviceConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE id=$1`, id))
}

func (c *deviceConnection) FindByTokenHash(ctx context.Context, hash string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE token_hash=$1`, hash))
}

func (c *deviceConnection) FindByPairCode(ctx context.Context, code string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE pair_code=$1`, code))
}

func (c *deviceConnection) FindByStation(ctx context.Context, stationID uuid.UUID) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE station_id=$1`, stationID))
}

func (c *deviceConnection) FindAll(ctx context.Context) ([]entity.Device, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+deviceColumns+` FROM devices ORDER BY paired_at NULLS FIRST, name`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Device{}
	for rows.Next() {
		d, err := scanDevice(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, d)
	}
	return out, rows.Err()
}

func (c *deviceConnection) Pair(ctx context.Context, id, stationID uuid.UUID, name string) (entity.Device, error) {
	db := conn(ctx, c.db)
	// Stasiun hanya boleh dipegang satu TV: lepaskan TV lama bila ada.
	if _, err := db.Exec(ctx, `UPDATE devices SET station_id=NULL, updated_at=NOW() WHERE station_id=$1 AND id<>$2`, stationID, id); err != nil {
		return entity.Device{}, err
	}
	return scanDevice(db.QueryRow(ctx, `UPDATE devices SET station_id=$1, name=$2, pair_code=NULL, paired_at=NOW(), updated_at=NOW()
		WHERE id=$3 RETURNING `+deviceColumns, stationID, name, id))
}

func (c *deviceConnection) Update(ctx context.Context, id uuid.UUID, name string, stationID *uuid.UUID) (entity.Device, error) {
	db := conn(ctx, c.db)
	if stationID != nil {
		if _, err := db.Exec(ctx, `UPDATE devices SET station_id=NULL WHERE station_id=$1 AND id<>$2`, *stationID, id); err != nil {
			return entity.Device{}, err
		}
	}
	return scanDevice(db.QueryRow(ctx, `UPDATE devices SET name=$1, station_id=COALESCE($2, station_id), updated_at=NOW()
		WHERE id=$3 RETURNING `+deviceColumns, name, stationID, id))
}

func (c *deviceConnection) Unpair(ctx context.Context, id uuid.UUID, pairCode string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET station_id=NULL, paired_at=NULL, pair_code=$1, updated_at=NOW()
		WHERE id=$2 RETURNING `+deviceColumns, pairCode, id))
}

func (c *deviceConnection) Delete(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `DELETE FROM devices WHERE id=$1`, id)
	return err
}

func (c *deviceConnection) Touch(ctx context.Context, id uuid.UUID, ip, model, appVersion string) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE devices SET last_seen_at=NOW(),
		ip_address=COALESCE(NULLIF($2,''), ip_address), model=COALESCE(NULLIF($3,''), model),
		app_version=COALESCE(NULLIF($4,''), app_version) WHERE id=$1`, id, ip, model, appVersion)
	return err
}

const callColumns = `c.id, c.device_id, c.station_id, COALESCE(s.name, d.name, ''), c.kind, c.message, c.payload, c.status, c.handled_by, c.created_at, c.handled_at`
const callFrom = ` FROM device_calls c LEFT JOIN stations s ON s.id = c.station_id LEFT JOIN devices d ON d.id = c.device_id`

func scanCall(row pgx.Row) (dc entity.DeviceCall, err error) {
	err = row.Scan(&dc.Id, &dc.DeviceId, &dc.StationId, &dc.StationName, &dc.Kind, &dc.Message, &dc.Payload, &dc.Status, &dc.HandledBy, &dc.CreatedAt, &dc.HandledAt)
	return
}

func (c *deviceConnection) CreateCall(ctx context.Context, dc entity.DeviceCall) (entity.DeviceCall, error) {
	var id uuid.UUID
	if err := conn(ctx, c.db).QueryRow(ctx, `INSERT INTO device_calls (device_id, station_id, kind, message, payload) VALUES ($1,$2,$3,$4,$5) RETURNING id`,
		dc.DeviceId, dc.StationId, dc.Kind, dc.Message, dc.Payload).Scan(&id); err != nil {
		return entity.DeviceCall{}, err
	}
	return scanCall(conn(ctx, c.db).QueryRow(ctx, `SELECT `+callColumns+callFrom+` WHERE c.id=$1`, id))
}

func (c *deviceConnection) FindCalls(ctx context.Context, status string, limit int) ([]entity.DeviceCall, error) {
	q := `SELECT ` + callColumns + callFrom
	args := []any{}
	if status != "" {
		args = append(args, status)
		q += ` WHERE c.status=$1`
	}
	args = append(args, limit)
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY c.created_at DESC LIMIT $`+itoa(len(args)), args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.DeviceCall{}
	for rows.Next() {
		dc, err := scanCall(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, dc)
	}
	return out, rows.Err()
}

func (c *deviceConnection) CountOpenCalls(ctx context.Context) (n int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM device_calls WHERE status='open'`).Scan(&n)
	return
}

func (c *deviceConnection) CloseCall(ctx context.Context, id uuid.UUID, by string) (entity.DeviceCall, error) {
	if _, err := conn(ctx, c.db).Exec(ctx, `UPDATE device_calls SET status='done', handled_by=$1, handled_at=NOW() WHERE id=$2`, by, id); err != nil {
		return entity.DeviceCall{}, err
	}
	return scanCall(conn(ctx, c.db).QueryRow(ctx, `SELECT `+callColumns+callFrom+` WHERE c.id=$1`, id))
}

func (c *deviceConnection) FindCall(ctx context.Context, id uuid.UUID) (entity.DeviceCall, error) {
	return scanCall(conn(ctx, c.db).QueryRow(ctx, `SELECT `+callColumns+callFrom+` WHERE c.id=$1`, id))
}

func (c *deviceConnection) SetHdmiInputs(ctx context.Context, id uuid.UUID, inputs []entity.HdmiInput) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET hdmi_inputs=$1, updated_at=NOW()
		WHERE id=$2 RETURNING `+deviceColumns, inputs, id))
}

func (c *deviceConnection) SetHdmiInput(ctx context.Context, id uuid.UUID, inputID string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET hdmi_input_id=$1, updated_at=NOW()
		WHERE id=$2 RETURNING `+deviceColumns, inputID, id))
}
