package repository

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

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

// IsUniqueViolation: pelanggaran indeks unik (kode SQLSTATE 23505).
func IsUniqueViolation(err error) bool {
	var pgErr *pgconn.PgError
	return errors.As(err, &pgErr) && pgErr.Code == "23505"
}

func itoa(value int) string { return strconv.Itoa(value) }

// NextNumber menghasilkan nomor harian berurutan, mis. TRX-20261028-0007.
func NextNumber(ctx context.Context, pool *pgxpool.Pool, prefix string, now time.Time) (string, error) {
	key := prefix + "-" + now.Format("20060102")
	var value int64
	err := conn(ctx, pool).QueryRow(ctx, `INSERT INTO counters (key, value) VALUES ($1, 1)
		ON CONFLICT (key) DO UPDATE SET value = counters.value + 1 RETURNING value`, key).Scan(&value)
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%s-%04d", key, value), nil
}

// NumberRepository membungkus NextNumber untuk disuntikkan ke service.
type NumberRepository struct{ db *pgxpool.Pool }

func NewNumberRepository(db *pgxpool.Pool) *NumberRepository { return &NumberRepository{db: db} }

func (r *NumberRepository) Next(ctx context.Context, prefix string, now time.Time) (string, error) {
	return NextNumber(ctx, r.db, prefix, now)
}
