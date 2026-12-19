package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const transactionColumns = `id, number, session_id, station_name, customer_name, rental_amount, fnb_amount, discount, tax, total, paid,
	change_amount, payment_method, play_seconds, status, note, cashier_id, cashier_name, shift_id, member_id,
	points_earned, points_redeemed, points_discount, created_at, voided_at, member_time_minutes`

type TransactionQuery struct {
	From, To time.Time
	Search   string
	Method   string
	Status   string
	Page     int
	Limit    int
}

// TransactionRepository: semua method disaring tenant di ctx.
type TransactionRepository interface {
	Create(context.Context, entity.Transaction, []entity.TransactionItem) (entity.Transaction, error)
	FindById(context.Context, uuid.UUID) (entity.Transaction, error)
	FindItems(context.Context, uuid.UUID) ([]entity.TransactionItem, error)
	Find(context.Context, TransactionQuery) ([]entity.Transaction, int64, error)
	Summary(context.Context, TransactionQuery) (count, total, rental, fnb int64, err error)
	Void(context.Context, uuid.UUID) (entity.Transaction, error)
	// FindPaidBySession: transaksi lunas (belum dibatalkan) milik sebuah sesi,
	// urut dari yang terlama.
	FindPaidBySession(context.Context, uuid.UUID) ([]entity.Transaction, error)
	// SessionActive: sesi transaksi ini masih menempati stasiun.
	SessionActive(ctx context.Context, sessionID uuid.UUID) (bool, error)
	SetPlaySeconds(ctx context.Context, id uuid.UUID, seconds int64) error
}

type transactionConnection struct{ db *pgxpool.Pool }

func NewTransactionRepository(db *pgxpool.Pool) TransactionRepository {
	return &transactionConnection{db: db}
}

func scanTransaction(row pgx.Row) (t entity.Transaction, err error) {
	err = row.Scan(&t.Id, &t.Number, &t.SessionId, &t.StationName, &t.CustomerName, &t.RentalAmount, &t.FnbAmount, &t.Discount,
		&t.Tax, &t.Total, &t.Paid, &t.ChangeAmount, &t.PaymentMethod, &t.PlaySeconds, &t.Status, &t.Note, &t.CashierId,
		&t.CashierName, &t.ShiftId, &t.MemberId, &t.PointsEarned, &t.PointsRedeemed, &t.PointsDiscount, &t.CreatedAt, &t.VoidedAt,
		&t.MemberTimeMinutes)
	return
}

func (c *transactionConnection) Create(ctx context.Context, t entity.Transaction, items []entity.TransactionItem) (entity.Transaction, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Transaction{}, err
	}
	db := conn(ctx, c.db)
	out, err := scanTransaction(db.QueryRow(ctx, `INSERT INTO transactions (tenant_id, number, session_id, station_name, customer_name,
		rental_amount, fnb_amount, discount, tax, total, paid, change_amount, payment_method, play_seconds, note, cashier_id, cashier_name, member_id,
		points_earned, points_redeemed, points_discount, member_time_minutes, shift_id)
		VALUES ($18,$1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$19,$20,$21,$22,
			(SELECT id FROM shifts WHERE tenant_id=$18 AND status='open' LIMIT 1)) RETURNING `+transactionColumns,
		t.Number, t.SessionId, t.StationName, t.CustomerName, t.RentalAmount, t.FnbAmount, t.Discount, t.Tax, t.Total, t.Paid,
		t.ChangeAmount, t.PaymentMethod, t.PlaySeconds, t.Note, t.CashierId, t.CashierName, t.MemberId, tid,
		t.PointsEarned, t.PointsRedeemed, t.PointsDiscount, t.MemberTimeMinutes))
	if err != nil {
		return out, err
	}
	for _, it := range items {
		if _, err := db.Exec(ctx, `INSERT INTO transaction_items (tenant_id, transaction_id, kind, product_id, name, qty, price, subtotal)
			VALUES ($1,$2,$3,$4,$5,$6,$7,$8)`, tid, out.Id, it.Kind, it.ProductId, it.Name, it.Qty, it.Price, it.Subtotal); err != nil {
			return out, err
		}
	}
	return out, nil
}

func (c *transactionConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Transaction, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Transaction{}, err
	}
	return scanTransaction(conn(ctx, c.db).QueryRow(ctx, `SELECT `+transactionColumns+` FROM transactions
		WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *transactionConnection) FindItems(ctx context.Context, id uuid.UUID) ([]entity.TransactionItem, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT id, transaction_id, kind, product_id, name, qty, price, subtotal
		FROM transaction_items WHERE transaction_id=$1 AND tenant_id=$2 ORDER BY kind DESC, name`, id, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.TransactionItem{}
	for rows.Next() {
		var it entity.TransactionItem
		if err := rows.Scan(&it.Id, &it.TransactionId, &it.Kind, &it.ProductId, &it.Name, &it.Qty, &it.Price, &it.Subtotal); err != nil {
			return nil, err
		}
		out = append(out, it)
	}
	return out, rows.Err()
}

func transactionWhere(tid uuid.UUID, q TransactionQuery) (string, []any) {
	where := ` WHERE tenant_id = $1 AND created_at >= $2 AND created_at < $3`
	args := []any{tid, q.From, q.To}
	if q.Search != "" {
		args = append(args, "%"+q.Search+"%")
		n := itoa(len(args))
		where += ` AND (number ILIKE $` + n + ` OR station_name ILIKE $` + n + ` OR customer_name ILIKE $` + n + `)`
	}
	if q.Method != "" {
		args = append(args, q.Method)
		where += ` AND payment_method = $` + itoa(len(args))
	}
	if q.Status != "" {
		args = append(args, q.Status)
		where += ` AND status = $` + itoa(len(args))
	}
	return where, args
}

func (c *transactionConnection) Find(ctx context.Context, q TransactionQuery) ([]entity.Transaction, int64, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, 0, err
	}
	db := conn(ctx, c.db)
	where, args := transactionWhere(tid, q)
	var total int64
	if err := db.QueryRow(ctx, `SELECT COUNT(*) FROM transactions`+where, args...).Scan(&total); err != nil {
		return nil, 0, err
	}
	args = append(args, q.Limit, (q.Page-1)*q.Limit)
	rows, err := db.Query(ctx, `SELECT `+transactionColumns+` FROM transactions`+where+
		` ORDER BY created_at DESC LIMIT $`+itoa(len(args)-1)+` OFFSET $`+itoa(len(args)), args...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()
	out := []entity.Transaction{}
	for rows.Next() {
		t, err := scanTransaction(rows)
		if err != nil {
			return nil, 0, err
		}
		out = append(out, t)
	}
	return out, total, rows.Err()
}

func (c *transactionConnection) Summary(ctx context.Context, q TransactionQuery) (count, total, rental, fnb int64, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	q.Status = "paid"
	where, args := transactionWhere(tid, q)
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*), COALESCE(SUM(total),0), COALESCE(SUM(rental_amount),0), COALESCE(SUM(fnb_amount),0)
		FROM transactions`+where, args...).Scan(&count, &total, &rental, &fnb)
	return
}

func (c *transactionConnection) Void(ctx context.Context, id uuid.UUID) (entity.Transaction, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Transaction{}, err
	}
	return scanTransaction(conn(ctx, c.db).QueryRow(ctx, `UPDATE transactions SET status='void', voided_at=NOW()
		WHERE id=$1 AND tenant_id=$2 AND status='paid' RETURNING `+transactionColumns, id, tid))
}

func (c *transactionConnection) FindPaidBySession(ctx context.Context, sessionID uuid.UUID) ([]entity.Transaction, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+transactionColumns+` FROM transactions
		WHERE session_id=$1 AND tenant_id=$2 AND status='paid' ORDER BY created_at, number`, sessionID, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Transaction{}
	for rows.Next() {
		t, err := scanTransaction(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, t)
	}
	return out, rows.Err()
}

func (c *transactionConnection) SessionActive(ctx context.Context, sessionID uuid.UUID) (bool, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return false, err
	}
	var active bool
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM sessions WHERE id=$1 AND tenant_id=$2
		AND status IN ('running','paused','ended'))`, sessionID, tid).Scan(&active)
	return active, err
}

func (c *transactionConnection) SetPlaySeconds(ctx context.Context, id uuid.UUID, seconds int64) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE transactions SET play_seconds=$1 WHERE id=$2 AND tenant_id=$3`, seconds, id, tid)
	return err
}
