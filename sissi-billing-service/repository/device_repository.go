package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const deviceColumns = `id, kind, specs, tenant_id, name, token_hash, pair_code, station_id, model, app_version, ip_address, hdmi_inputs, hdmi_input_id, tv_control, last_seen_at, paired_at, created_at, updated_at`

// DeviceRepository. Ada dua kelompok method:
//
//   - "TV sendiri" (tanpa tenant): dipanggil atas nama TV yang sudah
//     dikenali dari token-nya, atau dari kode pairing yang diketik kasir.
//     TV yang belum dipasangkan memang belum punya tenant.
//   - "Kasir" (disaring tenant di ctx): semua yang dipakai monitor kasir.
type DeviceRepository interface {
	// ── TV sendiri / tanpa tenant ──
	Create(context.Context, entity.Device) (entity.Device, error)
	FindByTokenHash(context.Context, string) (entity.Device, error)
	// FindPendingByPairCode: TV yang belum dipasangkan dengan kode itu.
	FindPendingByPairCode(context.Context, string) (entity.Device, error)
	// FindAnyById tanpa saringan tenant: hanya untuk callback hub
	// (TV tersambung/terputus), yang tidak membawa ctx tenant.
	FindAnyById(context.Context, uuid.UUID) (entity.Device, error)
	PairCodeExists(context.Context, string) (bool, error)
	Touch(ctx context.Context, id uuid.UUID, ip, model, appVersion string) error
	// SetOwnHdmiInputs: daftar input yang dilaporkan TV; clearChoice
	// mengosongkan pilihan kasir yang sudah tidak ada di TV.
	SetOwnHdmiInputs(ctx context.Context, id uuid.UUID, inputs []entity.HdmiInput, clearChoice bool) (entity.Device, error)
	// SetOwnSpecs: spesifikasi yang dilaporkan PC warnet sendiri.
	SetOwnSpecs(ctx context.Context, id uuid.UUID, specs entity.DeviceSpecs) (entity.Device, error)

	// ── Kasir (tenant dari ctx) ──
	FindById(context.Context, uuid.UUID) (entity.Device, error)
	FindByStation(context.Context, uuid.UUID) (entity.Device, error)
	// FindAll: TV milik tenant (tidak termasuk TV yang menunggu pairing).
	FindAll(context.Context) ([]entity.Device, error)
	// Claim memasangkan TV yang masih menunggu pairing ke tenant di ctx.
	// Gagal (no rows) bila kodenya sudah diklaim pihak lain.
	Claim(ctx context.Context, id uuid.UUID, pairCode string, stationID uuid.UUID, name string) (entity.Device, error)
	Update(ctx context.Context, id uuid.UUID, name string, stationID *uuid.UUID) (entity.Device, error)
	// Unpair mengembalikan TV ke status belum dipasangkan: lepas dari
	// tenant & stasiun, nama kembali ke model, kode pairing baru.
	Unpair(ctx context.Context, id uuid.UUID, pairCode string) (entity.Device, error)
	Delete(context.Context, uuid.UUID) error
	SetHdmiInput(ctx context.Context, id uuid.UUID, inputID string) (entity.Device, error)
	SetTvControl(ctx context.Context, id uuid.UUID, control entity.TvControl) (entity.Device, error)

	// CreateCall memakai tenant di ctx (middleware TV mengisinya dari TV).
	CreateCall(context.Context, entity.DeviceCall) (entity.DeviceCall, error)
	FindCall(context.Context, uuid.UUID) (entity.DeviceCall, error)
	FindCalls(ctx context.Context, status string, limit int) ([]entity.DeviceCall, error)
	CountOpenCalls(context.Context) (int64, error)
	CloseCall(ctx context.Context, id uuid.UUID, by string) (entity.DeviceCall, error)
}

type deviceConnection struct{ db *pgxpool.Pool }

func NewDeviceRepository(db *pgxpool.Pool) DeviceRepository { return &deviceConnection{db: db} }

func scanDevice(row pgx.Row) (d entity.Device, err error) {
	err = row.Scan(&d.Id, &d.Kind, &d.Specs, &d.TenantId, &d.Name, &d.TokenHash, &d.PairCode, &d.StationId, &d.Model, &d.AppVersion, &d.IpAddress,
		&d.HdmiInputs, &d.HdmiInputId, &d.TvControl, &d.LastSeenAt, &d.PairedAt, &d.CreatedAt, &d.UpdatedAt)
	if d.HdmiInputs == nil {
		d.HdmiInputs = []entity.HdmiInput{}
	}
	return
}

func collectDevices(rows pgx.Rows, err error) ([]entity.Device, error) {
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

// ── TV sendiri ───────────────────────────────────────────────────────────

func (c *deviceConnection) Create(ctx context.Context, d entity.Device) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO devices (name, token_hash, pair_code, model, app_version, ip_address, last_seen_at, kind, specs)
		VALUES ($1,$2,$3,$4,$5,$6,NOW(),$7,$8) RETURNING `+deviceColumns, d.Name, d.TokenHash, d.PairCode, d.Model, d.AppVersion, d.IpAddress, d.Kind, d.Specs))
}

func (c *deviceConnection) FindByTokenHash(ctx context.Context, hash string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE token_hash=$1`, hash))
}

func (c *deviceConnection) FindPendingByPairCode(ctx context.Context, code string) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices
		WHERE pair_code=$1 AND tenant_id IS NULL`, code))
}

func (c *deviceConnection) FindAnyById(ctx context.Context, id uuid.UUID) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE id=$1`, id))
}

func (c *deviceConnection) PairCodeExists(ctx context.Context, code string) (exists bool, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM devices WHERE pair_code=$1)`, code).Scan(&exists)
	return
}

func (c *deviceConnection) Touch(ctx context.Context, id uuid.UUID, ip, model, appVersion string) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE devices SET last_seen_at=NOW(),
		ip_address=COALESCE(NULLIF($2,''), ip_address), model=COALESCE(NULLIF($3,''), model),
		app_version=COALESCE(NULLIF($4,''), app_version) WHERE id=$1`, id, ip, model, appVersion)
	return err
}

func (c *deviceConnection) SetOwnHdmiInputs(ctx context.Context, id uuid.UUID, inputs []entity.HdmiInput, clearChoice bool) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET hdmi_inputs=$1,
		hdmi_input_id=CASE WHEN $3 THEN '' ELSE hdmi_input_id END, updated_at=NOW()
		WHERE id=$2 RETURNING `+deviceColumns, inputs, id, clearChoice))
}

func (c *deviceConnection) SetOwnSpecs(ctx context.Context, id uuid.UUID, specs entity.DeviceSpecs) (entity.Device, error) {
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET specs=$1, updated_at=NOW()
		WHERE id=$2 RETURNING `+deviceColumns, specs, id))
}

// ── Kasir (tenant dari ctx) ──────────────────────────────────────────────

func (c *deviceConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *deviceConnection) FindByStation(ctx context.Context, stationID uuid.UUID) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `SELECT `+deviceColumns+` FROM devices
		WHERE station_id=$1 AND tenant_id=$2`, stationID, tid))
}

func (c *deviceConnection) FindAll(ctx context.Context) ([]entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return collectDevices(conn(ctx, c.db).Query(ctx, `SELECT `+deviceColumns+` FROM devices WHERE tenant_id=$1
		ORDER BY paired_at NULLS FIRST, name`, tid))
}

func (c *deviceConnection) Claim(ctx context.Context, id uuid.UUID, pairCode string, stationID uuid.UUID, name string) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET tenant_id=$1, station_id=$2, name=$3, pair_code=NULL,
		paired_at=NOW(), updated_at=NOW()
		WHERE id=$4 AND pair_code=$5 AND tenant_id IS NULL RETURNING `+deviceColumns, tid, stationID, name, id, pairCode))
}

func (c *deviceConnection) Update(ctx context.Context, id uuid.UUID, name string, stationID *uuid.UUID) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET name=$1, station_id=COALESCE($2, station_id), updated_at=NOW()
		WHERE id=$3 AND tenant_id=$4 RETURNING `+deviceColumns, name, stationID, id, tid))
}

func (c *deviceConnection) Unpair(ctx context.Context, id uuid.UUID, pairCode string) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET tenant_id=NULL, station_id=NULL, paired_at=NULL,
		pair_code=$1, name=CASE WHEN model <> '' THEN model ELSE name END, hdmi_input_id='', tv_control='{}', updated_at=NOW()
		WHERE id=$2 AND tenant_id=$3 RETURNING `+deviceColumns, pairCode, id, tid))
}

func (c *deviceConnection) Delete(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `DELETE FROM devices WHERE id=$1 AND tenant_id=$2`, id, tid)
	return err
}

func (c *deviceConnection) SetTvControl(ctx context.Context, id uuid.UUID, control entity.TvControl) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET tv_control=$1, updated_at=NOW()
		WHERE id=$2 AND tenant_id=$3 RETURNING `+deviceColumns, control, id, tid))
}

func (c *deviceConnection) SetHdmiInput(ctx context.Context, id uuid.UUID, inputID string) (entity.Device, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Device{}, err
	}
	return scanDevice(conn(ctx, c.db).QueryRow(ctx, `UPDATE devices SET hdmi_input_id=$1, updated_at=NOW()
		WHERE id=$2 AND tenant_id=$3 RETURNING `+deviceColumns, inputID, id, tid))
}

const callColumns = `c.id, c.device_id, c.station_id, COALESCE(s.name, d.name, ''), c.source, c.kind, c.message, c.payload, c.status, c.handled_by, c.created_at, c.handled_at`

// callFrom: nama TV hanya diambil bila TV-nya masih milik tenant yang sama.
const callFrom = ` FROM device_calls c LEFT JOIN stations s ON s.id = c.station_id AND s.tenant_id = c.tenant_id
	LEFT JOIN devices d ON d.id = c.device_id AND d.tenant_id = c.tenant_id`

func scanCall(row pgx.Row) (dc entity.DeviceCall, err error) {
	err = row.Scan(&dc.Id, &dc.DeviceId, &dc.StationId, &dc.StationName, &dc.Source, &dc.Kind, &dc.Message, &dc.Payload, &dc.Status, &dc.HandledBy, &dc.CreatedAt, &dc.HandledAt)
	return
}

func (c *deviceConnection) CreateCall(ctx context.Context, dc entity.DeviceCall) (entity.DeviceCall, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.DeviceCall{}, err
	}
	source := dc.Source
	if source == "" {
		source = entity.CallSourceDevice
	}
	var id uuid.UUID
	if err := conn(ctx, c.db).QueryRow(ctx, `INSERT INTO device_calls (tenant_id, device_id, station_id, source, kind, message, payload)
		VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id`, tid, dc.DeviceId, dc.StationId, source, dc.Kind, dc.Message, dc.Payload).Scan(&id); err != nil {
		return entity.DeviceCall{}, err
	}
	return c.FindCall(ctx, id)
}

func (c *deviceConnection) FindCalls(ctx context.Context, status string, limit int) ([]entity.DeviceCall, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	q := `SELECT ` + callColumns + callFrom + ` WHERE c.tenant_id=$1`
	args := []any{tid}
	if status != "" {
		args = append(args, status)
		q += ` AND c.status=$2`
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
	tid, err := tenantID(ctx)
	if err != nil {
		return 0, err
	}
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM device_calls WHERE tenant_id=$1 AND status='open'`, tid).Scan(&n)
	return
}

func (c *deviceConnection) CloseCall(ctx context.Context, id uuid.UUID, by string) (entity.DeviceCall, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.DeviceCall{}, err
	}
	if _, err := conn(ctx, c.db).Exec(ctx, `UPDATE device_calls SET status='done', handled_by=$1, handled_at=NOW()
		WHERE id=$2 AND tenant_id=$3`, by, id, tid); err != nil {
		return entity.DeviceCall{}, err
	}
	return c.FindCall(ctx, id)
}

func (c *deviceConnection) FindCall(ctx context.Context, id uuid.UUID) (entity.DeviceCall, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.DeviceCall{}, err
	}
	return scanCall(conn(ctx, c.db).QueryRow(ctx, `SELECT `+callColumns+callFrom+` WHERE c.id=$1 AND c.tenant_id=$2`, id, tid))
}
