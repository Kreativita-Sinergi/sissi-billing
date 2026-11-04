package repository

import (
	"context"
	"fmt"
	"strings"
	"sync"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// SyncRepository melayani dua sisi sinkron hybrid:
//
//   - LOKAL: konfigurasi & antrean (sync_config, sync_outbox).
//   - CLOUD: kunci sinkron (sync_links) dan penerapan perubahan ke rental mirror.
//
// Tenant selalu diberikan eksplisit: worker & /sync/push tidak membawa ctx login.
type SyncRepository interface {
	// ── Lokal ──
	GetConfig(ctx context.Context) (entity.SyncConfig, error)
	SaveConfig(ctx context.Context, enabled bool, tenantID *uuid.UUID, cloudURL, syncKey string) error
	// EnqueueSnapshot mengganti isi antrean dengan reset + salinan penuh data tenant.
	EnqueueSnapshot(ctx context.Context, tenantID uuid.UUID) (int64, error)
	PendingCount(ctx context.Context) (int64, error)
	NextBatch(ctx context.Context, limit int) ([]entity.SyncChange, error)
	// Ack membuang antrean yang sudah diterima cloud (per seq, bukan rentang:
	// transaksi yang belum commit bisa punya seq lebih kecil) dan mencatatnya.
	Ack(ctx context.Context, seqs []int64) error
	MarkError(ctx context.Context, message string) error
	ClearOutbox(ctx context.Context) error

	// ── Cloud ──
	FindLinkTenant(ctx context.Context, keyHash string) (uuid.UUID, error)
	FindLink(ctx context.Context, tenantID uuid.UUID) (entity.SyncLink, error)
	SaveLink(ctx context.Context, tenantID uuid.UUID, keyHash, by string) error
	// DeleteLink juga mengembalikan rental ke mode biasa.
	DeleteLink(ctx context.Context, tenantID uuid.UUID) error
	TouchLink(ctx context.Context, tenantID uuid.UUID, ip string, count int) error
	SetMirror(ctx context.Context, tenantID uuid.UUID) error
	ResetTenant(ctx context.Context, tenantID uuid.UUID) error
	Upsert(ctx context.Context, tenantID uuid.UUID, table string, row []byte) error
	Delete(ctx context.Context, tenantID uuid.UUID, table, rowID string) error
}

type syncConnection struct {
	db   *pgxpool.Pool
	mu   sync.Mutex
	cols map[string][]string
}

func NewSyncRepository(db *pgxpool.Pool) SyncRepository {
	return &syncConnection{db: db, cols: map[string][]string{}}
}

// ── Lokal ────────────────────────────────────────────────────────────────

// ensureConfig: baris konfigurasi selalu ada (bisa hilang ikut TRUNCATE tenants CASCADE).
func (c *syncConnection) ensureConfig(ctx context.Context) error {
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO sync_config (id) VALUES (TRUE) ON CONFLICT (id) DO NOTHING`)
	return err
}

func (c *syncConnection) GetConfig(ctx context.Context) (s entity.SyncConfig, err error) {
	if err = c.ensureConfig(ctx); err != nil {
		return
	}
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT enabled, tenant_id, cloud_url, sync_key, last_push_at, last_error,
		last_error_at, pushed_total, updated_at FROM sync_config WHERE id`).Scan(
		&s.Enabled, &s.TenantId, &s.CloudUrl, &s.SyncKey, &s.LastPushAt, &s.LastError, &s.LastErrorAt, &s.PushedTotal, &s.UpdatedAt)
	return
}

func (c *syncConnection) SaveConfig(ctx context.Context, enabled bool, tenantID *uuid.UUID, cloudURL, syncKey string) error {
	if err := c.ensureConfig(ctx); err != nil {
		return err
	}
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE sync_config SET enabled=$1, tenant_id=$2, cloud_url=$3, sync_key=$4,
		last_error='', last_error_at=NULL, updated_at=NOW() WHERE id`, enabled, tenantID, cloudURL, syncKey)
	return err
}

func (c *syncConnection) EnqueueSnapshot(ctx context.Context, tenantID uuid.UUID) (int64, error) {
	db := conn(ctx, c.db)
	// Tunggu penulis yang sedang mengisi antrean selesai, lalu ganti isinya.
	if _, err := db.Exec(ctx, `LOCK TABLE sync_outbox IN EXCLUSIVE MODE`); err != nil {
		return 0, err
	}
	if _, err := db.Exec(ctx, `DELETE FROM sync_outbox`); err != nil {
		return 0, err
	}
	if _, err := db.Exec(ctx, `INSERT INTO sync_outbox (table_name, op, row_id) VALUES ('', 'reset', $1)`, tenantID.String()); err != nil {
		return 0, err
	}
	var total int64
	for _, t := range entity.SyncTables {
		tag, err := db.Exec(ctx, fmt.Sprintf(`INSERT INTO sync_outbox (table_name, op, row_id, row_data)
			SELECT %s, 'upsert', COALESCE(to_jsonb(x) ->> 'id', x.tenant_id::text), to_jsonb(x) - 'qris_image'
			FROM %s x WHERE x.tenant_id = $1`, quoteLiteral(t), pgx.Identifier{t}.Sanitize()), tenantID)
		if err != nil {
			return 0, fmt.Errorf("snapshot %s: %w", t, err)
		}
		total += tag.RowsAffected()
	}
	return total, nil
}

func quoteLiteral(s string) string { return "'" + strings.ReplaceAll(s, "'", "''") + "'" }

func (c *syncConnection) PendingCount(ctx context.Context) (n int64, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM sync_outbox`).Scan(&n)
	return
}

func (c *syncConnection) NextBatch(ctx context.Context, limit int) ([]entity.SyncChange, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT seq, table_name, op, row_id, row_data FROM sync_outbox ORDER BY seq LIMIT $1`, limit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.SyncChange{}
	for rows.Next() {
		var ch entity.SyncChange
		var data []byte
		if err := rows.Scan(&ch.Seq, &ch.Table, &ch.Op, &ch.RowId, &data); err != nil {
			return nil, err
		}
		ch.Row = data
		out = append(out, ch)
	}
	return out, rows.Err()
}

func (c *syncConnection) Ack(ctx context.Context, seqs []int64) error {
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `DELETE FROM sync_outbox WHERE seq = ANY($1)`, seqs); err != nil {
		return err
	}
	_, err := db.Exec(ctx, `UPDATE sync_config SET last_push_at=NOW(), pushed_total=pushed_total+$1,
		last_error='', last_error_at=NULL WHERE id`, len(seqs))
	return err
}

func (c *syncConnection) MarkError(ctx context.Context, message string) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE sync_config SET last_error=$1, last_error_at=NOW() WHERE id`, message)
	return err
}

func (c *syncConnection) ClearOutbox(ctx context.Context) error {
	_, err := conn(ctx, c.db).Exec(ctx, `DELETE FROM sync_outbox`)
	return err
}
