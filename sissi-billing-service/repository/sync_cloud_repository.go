package repository

import (
	"context"
	"encoding/json"
	"fmt"
	"strings"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

// ── Cloud ────────────────────────────────────────────────────────────────

func (c *syncConnection) FindLinkTenant(ctx context.Context, keyHash string) (id uuid.UUID, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT tenant_id FROM sync_links WHERE key_hash=$1`, keyHash).Scan(&id)
	return
}

func (c *syncConnection) FindLink(ctx context.Context, tenantID uuid.UUID) (l entity.SyncLink, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT tenant_id, created_by, created_at, last_push_at, last_ip, pushed_total
		FROM sync_links WHERE tenant_id=$1`, tenantID).Scan(&l.TenantId, &l.CreatedBy, &l.CreatedAt, &l.LastPushAt, &l.LastIp, &l.PushedTotal)
	return
}

func (c *syncConnection) SaveLink(ctx context.Context, tenantID uuid.UUID, keyHash, by string) error {
	_, err := conn(ctx, c.db).Exec(ctx, `INSERT INTO sync_links (tenant_id, key_hash, created_by) VALUES ($1,$2,$3)
		ON CONFLICT (tenant_id) DO UPDATE SET key_hash=EXCLUDED.key_hash, created_by=EXCLUDED.created_by, created_at=NOW()`,
		tenantID, keyHash, by)
	return err
}

func (c *syncConnection) DeleteLink(ctx context.Context, tenantID uuid.UUID) error {
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `DELETE FROM sync_links WHERE tenant_id=$1`, tenantID); err != nil {
		return err
	}
	_, err := db.Exec(ctx, `UPDATE tenants SET sync_mode='none', updated_at=NOW() WHERE id=$1`, tenantID)
	return err
}

func (c *syncConnection) TouchLink(ctx context.Context, tenantID uuid.UUID, ip string, count int) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE sync_links SET last_push_at=NOW(), last_ip=$2, pushed_total=pushed_total+$3
		WHERE tenant_id=$1`, tenantID, ip, count)
	return err
}

func (c *syncConnection) SetMirror(ctx context.Context, tenantID uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE tenants SET sync_mode='mirror', updated_at=NOW()
		WHERE id=$1 AND kind='rental' AND sync_mode <> 'mirror'`, tenantID)
	return err
}

// ResetTenant menghapus data rental di cloud (kecuali akun & pengaturan)
// sebelum menerima snapshot penuh dari server lokal. Perangkat yang terpasang
// di cloud dilepas karena stasiunnya akan diganti.
func (c *syncConnection) ResetTenant(ctx context.Context, tenantID uuid.UUID) error {
	db := conn(ctx, c.db)
	stmts := []string{
		`DELETE FROM device_calls WHERE tenant_id=$1`,
		`UPDATE devices SET tenant_id=NULL, station_id=NULL, paired_at=NULL, hdmi_input_id='', tv_control='{}', updated_at=NOW() WHERE tenant_id=$1`,
	}
	for i := len(entity.SyncTables) - 1; i >= 0; i-- {
		if t := entity.SyncTables[i]; t != "settings" {
			stmts = append(stmts, fmt.Sprintf(`DELETE FROM %s WHERE tenant_id=$1`, pgx.Identifier{t}.Sanitize()))
		}
	}
	stmts = append(stmts, `DELETE FROM counters WHERE tenant_id=$1`)
	for _, q := range stmts {
		if _, err := db.Exec(ctx, q, tenantID); err != nil {
			return fmt.Errorf("reset: %s: %w", q, err)
		}
	}
	return nil
}

// columns: kolom tabel (di-cache). Kolom yang tidak ada di server ini
// (versi berbeda) otomatis diabaikan jsonb_populate_record.
func (c *syncConnection) columns(ctx context.Context, table string) ([]string, error) {
	c.mu.Lock()
	cols, ok := c.cols[table]
	c.mu.Unlock()
	if ok {
		return cols, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT column_name FROM information_schema.columns
		WHERE table_schema = current_schema() AND table_name=$1 ORDER BY ordinal_position`, table)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var name string
		if err := rows.Scan(&name); err != nil {
			return nil, err
		}
		cols = append(cols, name)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if len(cols) == 0 {
		return nil, fmt.Errorf("tabel %s tidak ada", table)
	}
	c.mu.Lock()
	c.cols[table] = cols
	c.mu.Unlock()
	return cols, nil
}

func syncKey(table string) string {
	if table == "settings" {
		return "tenant_id"
	}
	return "id"
}

// Upsert menulis satu baris dari server lokal. tenant_id selalu dipaksa ke
// tenant pemilik kunci sinkron, dan kolom akun pengguna dikosongkan.
func (c *syncConnection) Upsert(ctx context.Context, tenantID uuid.UUID, table string, row []byte) error {
	if !entity.IsSyncTable(table) {
		return fmt.Errorf("tabel %q tidak disinkronkan", table)
	}
	all, err := c.columns(ctx, table)
	if err != nil {
		return err
	}
	var sent map[string]json.RawMessage
	if err := json.Unmarshal(row, &sent); err != nil {
		return fmt.Errorf("baris %s tidak valid: %w", table, err)
	}
	key := syncKey(table)
	if _, ok := sent[key]; !ok && key != "tenant_id" {
		return fmt.Errorf("baris %s tanpa %s", table, key)
	}
	nulled := map[string]bool{}
	for _, col := range entity.SyncUserColumns[table] {
		nulled[col] = true
	}
	// Hanya kolom yang dikirim server lokal (dan ada di server ini) yang
	// ditulis; kolom lain (mis. gambar QRIS) tetap nilai di cloud.
	var quoted, updates []string
	for _, col := range all {
		_, ok := sent[col]
		if !ok && col != "tenant_id" && !nulled[col] {
			continue
		}
		q := pgx.Identifier{col}.Sanitize()
		quoted = append(quoted, q)
		if col != key && col != "tenant_id" {
			updates = append(updates, q+"=EXCLUDED."+q)
		}
	}
	ident := pgx.Identifier{table}.Sanitize()
	if len(updates) == 0 {
		updates = append(updates, "tenant_id=EXCLUDED.tenant_id")
	}
	override := `jsonb_build_object('tenant_id', $2::uuid)`
	for _, col := range entity.SyncUserColumns[table] {
		override += fmt.Sprintf(` || jsonb_build_object('%s', NULL)`, col)
	}
	q := fmt.Sprintf(`INSERT INTO %s (%s) SELECT %s FROM jsonb_populate_record(NULL::%s, $1::jsonb || %s)
		ON CONFLICT (%s) DO UPDATE SET %s`,
		ident, strings.Join(quoted, ", "), strings.Join(quoted, ", "), ident, override,
		pgx.Identifier{key}.Sanitize(), strings.Join(updates, ", "))
	if key == "id" {
		// Jangan pernah menimpa baris milik rental lain yang kebetulan ber-id sama.
		q += fmt.Sprintf(` WHERE %s.tenant_id = $2::uuid`, ident)
	}
	_, err = conn(ctx, c.db).Exec(ctx, q, string(row), tenantID)
	return err
}

func (c *syncConnection) Delete(ctx context.Context, tenantID uuid.UUID, table, rowID string) error {
	if !entity.IsSyncTable(table) || table == "settings" {
		return nil
	}
	id, err := uuid.Parse(rowID)
	if err != nil {
		return nil
	}
	_, err = conn(ctx, c.db).Exec(ctx, fmt.Sprintf(`DELETE FROM %s WHERE id=$1 AND tenant_id=$2`, pgx.Identifier{table}.Sanitize()), id, tenantID)
	return err
}
