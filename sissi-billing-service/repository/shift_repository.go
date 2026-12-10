package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const shiftColumns = `id, user_id, user_name, status, opening_cash, closing_cash, expected_cash, cash_sales, non_cash_sales,
	transactions, note, closed_by, opened_at, closed_at`

// ShiftRepository: semua method disaring tenant di ctx.
type ShiftRepository interface {
	Open(context.Context, entity.Shift) (entity.Shift, error)
	FindOpen(context.Context) (entity.Shift, error)
	FindById(context.Context, uuid.UUID) (entity.Shift, error)
	Close(context.Context, entity.Shift) (entity.Shift, error)
	FindHistory(ctx context.Context, from, to time.Time) ([]entity.Shift, error)
	Totals(context.Context, uuid.UUID) (entity.ShiftTotals, error)
}

type shiftConnection struct{ db *pgxpool.Pool }

func NewShiftRepository(db *pgxpool.Pool) ShiftRepository { return &shiftConnection{db: db} }

func scanShift(row pgx.Row) (s entity.Shift, err error) {
	err = row.Scan(&s.Id, &s.UserId, &s.UserName, &s.Status, &s.OpeningCash, &s.ClosingCash, &s.ExpectedCash, &s.CashSales,
		&s.NonCashSales, &s.Transactions, &s.Note, &s.ClosedBy, &s.OpenedAt, &s.ClosedAt)
	return
}

func (c *shiftConnection) Open(ctx context.Context, s entity.Shift) (entity.Shift, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Shift{}, err
	}
	return scanShift(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO shifts (tenant_id, user_id, user_name, opening_cash, note)
		VALUES ($1,$2,$3,$4,$5) RETURNING `+shiftColumns, tid, s.UserId, s.UserName, s.OpeningCash, s.Note))
}

func (c *shiftConnection) FindOpen(ctx context.Context) (entity.Shift, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Shift{}, err
	}
	return scanShift(conn(ctx, c.db).QueryRow(ctx, `SELECT `+shiftColumns+` FROM shifts WHERE tenant_id=$1 AND status='open'`, tid))
}

func (c *shiftConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Shift, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Shift{}, err
	}
	return scanShift(conn(ctx, c.db).QueryRow(ctx, `SELECT `+shiftColumns+` FROM shifts WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *shiftConnection) Close(ctx context.Context, s entity.Shift) (entity.Shift, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Shift{}, err
	}
	return scanShift(conn(ctx, c.db).QueryRow(ctx, `UPDATE shifts SET status='closed', closing_cash=$1, expected_cash=$2,
		cash_sales=$3, non_cash_sales=$4, transactions=$5, note=$6, closed_by=$7, closed_at=NOW()
		WHERE id=$8 AND tenant_id=$9 AND status='open' RETURNING `+shiftColumns,
		s.ClosingCash, s.ExpectedCash, s.CashSales, s.NonCashSales, s.Transactions, s.Note, s.ClosedBy, s.Id, tid))
}

func (c *shiftConnection) FindHistory(ctx context.Context, from, to time.Time) ([]entity.Shift, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+shiftColumns+` FROM shifts
		WHERE tenant_id=$3 AND opened_at >= $1 AND opened_at < $2 ORDER BY opened_at DESC LIMIT 200`, from, to, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Shift{}
	for rows.Next() {
		s, err := scanShift(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, s)
	}
	return out, rows.Err()
}

func (c *shiftConnection) Totals(ctx context.Context, id uuid.UUID) (entity.ShiftTotals, error) {
	t := entity.ShiftTotals{ByMethod: map[string]int64{}}
	tid, err := tenantID(ctx)
	if err != nil {
		return t, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT payment_method, status, COUNT(*), COALESCE(SUM(total),0)
		FROM transactions WHERE shift_id=$1 AND tenant_id=$2 GROUP BY payment_method, status`, id, tid)
	if err != nil {
		return t, err
	}
	defer rows.Close()
	for rows.Next() {
		var method, status string
		var n int
		var sum int64
		if err := rows.Scan(&method, &status, &n, &sum); err != nil {
			return t, err
		}
		if status == "void" {
			t.Voided += n
			continue
		}
		t.Transactions += n
		t.ByMethod[method] += sum
		if method == entity.PaymentCash {
			t.CashSales += sum
		} else {
			t.NonCashSales += sum
		}
	}
	return t, rows.Err()
}
