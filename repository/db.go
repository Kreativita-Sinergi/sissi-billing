package repository

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"time"

	"sissi-billing/helper"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

// ErrNoTenant: query data rental dipanggil tanpa tenant di ctx. Repository
// menolak (fail closed) daripada membaca data semua rental.
var ErrNoTenant = errors.New("repository: tenant tidak ada di context")

// tenantID membaca tenant dari ctx (lihat helper.WithTenant). Semua query
// data milik rental WAJIB memakai nilai ini di WHERE / INSERT.
func tenantID(ctx context.Context) (uuid.UUID, error) {
	if id, ok := helper.TenantID(ctx); ok {
		return id, nil
	}
	return uuid.Nil, ErrNoTenant
}

// DBTX is the small pgx surface shared by pgxpool.Pool and pgx.Tx.
type DBTX interface {
	Exec(context.Context, string, ...any) (pgconn.CommandTag, error)
	Query(context.Context, string, ...any) (pgx.Rows, error)
	QueryRow(context.Context, string, ...any) pgx.Row
}

type txKey struct{}

// conn memakai transaksi yang dibawa ctx (lihat TxManager.Do) bila ada,
// selain itu pool. Dengan begitu repository tidak perlu tahu apakah ia sedang
// dipanggil di dalam transaksi.
func conn(ctx context.Context, pool *pgxpool.Pool) DBTX {
	if tx, ok := ctx.Value(txKey{}).(pgx.Tx); ok {
		return tx
	}
	return pool
}

type TxManager interface {
	Do(ctx context.Context, fn func(ctx context.Context) error) error
}

type txManager struct{ db *pgxpool.Pool }

func NewTxManager(db *pgxpool.Pool) TxManager { return &txManager{db: db} }

func (m *txManager) Do(ctx context.Context, fn func(ctx context.Context) error) error {
	if _, ok := ctx.Value(txKey{}).(pgx.Tx); ok {
		return fn(ctx)
	}
	tx, err := m.db.Begin(ctx)
	if err != nil {
		return err
	}
	if err := fn(context.WithValue(ctx, txKey{}, tx)); err != nil {
		_ = tx.Rollback(ctx)
		return err
	}
	return tx.Commit(ctx)
}

func IsNoRows(err error) bool { return errors.Is(err, pgx.ErrNoRows) }

// affectedOne mengubah "0 baris berubah" menjadi pgx.ErrNoRows, supaya hapus
// data yang tidak ada (atau milik tenant lain) dilaporkan sebagai tidak
// ditemukan, bukan sukses.
func affectedOne(tag pgconn.CommandTag, err error) error {
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return pgx.ErrNoRows
	}
	return nil
}

// IsUniqueViolation: pelanggaran indeks unik (kode SQLSTATE 23505).
func IsUniqueViolation(err error) bool {
	var pgErr *pgconn.PgError
	return errors.As(err, &pgErr) && pgErr.Code == "23505"
}

func itoa(value int) string { return strconv.Itoa(value) }

// NextNumber menghasilkan nomor harian berurutan per rental, mis.
// TRX-20261028-0007.
func NextNumber(ctx context.Context, pool *pgxpool.Pool, prefix string, now time.Time) (string, error) {
	key := prefix + "-" + now.Format("20060102")
	value, err := nextCounter(ctx, pool, key)
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%s-%04d", key, value), nil
}

// nextCounter menaikkan penghitung atomik milik tenant di ctx.
func nextCounter(ctx context.Context, pool *pgxpool.Pool, key string) (value int64, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return 0, err
	}
	err = conn(ctx, pool).QueryRow(ctx, `INSERT INTO counters (tenant_id, key, value) VALUES ($1, $2, 1)
		ON CONFLICT (tenant_id, key) DO UPDATE SET value = counters.value + 1 RETURNING value`, tid, key).Scan(&value)
	return
}

// NumberRepository membungkus NextNumber untuk disuntikkan ke service.
type NumberRepository struct{ db *pgxpool.Pool }

func NewNumberRepository(db *pgxpool.Pool) *NumberRepository { return &NumberRepository{db: db} }

func (r *NumberRepository) Next(ctx context.Context, prefix string, now time.Time) (string, error) {
	return NextNumber(ctx, r.db, prefix, now)
}
