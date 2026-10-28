package repository

import (
	"context"
	"time"

	"sissi-billing/data/response"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// ReportTotals adalah angka ringkasan transaksi lunas di rentang [From, To).
type ReportTotals struct {
	Revenue, Rental, Fnb, Discount, Transactions, PlaySeconds, Voided, Sessions int64
	// Topups = uang isi ulang saldo yang diterima; BalanceUsed = penjualan yang dibayar pakai saldo.
	Topups, BalanceUsed int64
}

// ReportRepository: semua angka laporan hanya dari tenant di ctx.
type ReportRepository interface {
	Totals(ctx context.Context, from, to time.Time) (ReportTotals, error)
	Daily(ctx context.Context, from, to time.Time) ([]response.SeriesPoint, error)
	Hourly(ctx context.Context, from, to time.Time) ([]response.SeriesPoint, error)
	ByStation(ctx context.Context, from, to time.Time) ([]response.NamedValue, error)
	ByConsole(ctx context.Context, from, to time.Time) ([]response.NamedValue, error)
	ByPaymentMethod(ctx context.Context, from, to time.Time) ([]response.NamedValue, error)
	ByCashier(ctx context.Context, from, to time.Time) ([]response.NamedValue, error)
	TopProducts(ctx context.Context, from, to time.Time, limit int) ([]response.NamedValue, error)
}

type reportConnection struct{ db *pgxpool.Pool }

func NewReportRepository(db *pgxpool.Pool) ReportRepository { return &reportConnection{db: db} }

func (c *reportConnection) Totals(ctx context.Context, from, to time.Time) (t ReportTotals, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	db := conn(ctx, c.db)
	err = db.QueryRow(ctx, `SELECT
			COALESCE(SUM(total) FILTER (WHERE status='paid'),0),
			COALESCE(SUM(rental_amount) FILTER (WHERE status='paid'),0),
			COALESCE(SUM(fnb_amount) FILTER (WHERE status='paid'),0),
			COALESCE(SUM(discount) FILTER (WHERE status='paid'),0),
			COUNT(*) FILTER (WHERE status='paid'),
			COALESCE(SUM(play_seconds) FILTER (WHERE status='paid'),0),
			COUNT(*) FILTER (WHERE status='void'),
			COALESCE(SUM(total) FILTER (WHERE status='paid' AND payment_method='balance'),0)
		FROM transactions WHERE tenant_id=$3 AND created_at >= $1 AND created_at < $2`, from, to, tid).Scan(
		&t.Revenue, &t.Rental, &t.Fnb, &t.Discount, &t.Transactions, &t.PlaySeconds, &t.Voided, &t.BalanceUsed)
	if err != nil {
		return
	}
	if err = db.QueryRow(ctx, `SELECT COALESCE(SUM(paid),0) FROM member_ledger WHERE tenant_id=$3 AND type='topup'
		AND created_at >= $1 AND created_at < $2`, from, to, tid).Scan(&t.Topups); err != nil {
		return
	}
	err = db.QueryRow(ctx, `SELECT COUNT(*) FROM sessions WHERE tenant_id=$3 AND started_at >= $1 AND started_at < $2
		AND status <> 'cancelled'`, from, to, tid).Scan(&t.Sessions)
	return
}

func collectSeries(rows pgx.Rows, err error) ([]response.SeriesPoint, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []response.SeriesPoint{}
	for rows.Next() {
		var p response.SeriesPoint
		if err := rows.Scan(&p.Label, &p.Revenue, &p.Sessions); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func collectNamed(rows pgx.Rows, err error) ([]response.NamedValue, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []response.NamedValue{}
	for rows.Next() {
		var p response.NamedValue
		if err := rows.Scan(&p.Name, &p.Value, &p.Count, &p.Seconds); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// scoped menjalankan query laporan dengan tenant sebagai parameter terakhir.
func (c *reportConnection) scoped(ctx context.Context, query string, args ...any) (pgx.Rows, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	return conn(ctx, c.db).Query(ctx, query, append(args, tid)...)
}

// Daily: satu titik per hari, termasuk hari tanpa transaksi.
func (c *reportConnection) Daily(ctx context.Context, from, to time.Time) ([]response.SeriesPoint, error) {
	return collectSeries(c.scoped(ctx, `
		WITH days AS (
			SELECT generate_series(date_trunc('day', $1::timestamptz), $2::timestamptz - interval '1 second', interval '1 day') AS d
		)
		SELECT to_char(days.d, 'YYYY-MM-DD'),
			COALESCE(SUM(t.total) FILTER (WHERE t.status='paid'),0)::bigint,
			COUNT(t.id) FILTER (WHERE t.status='paid')
		FROM days LEFT JOIN transactions t ON t.tenant_id = $3
			AND t.created_at >= days.d AND t.created_at < days.d + interval '1 day'
		GROUP BY days.d ORDER BY days.d`, from, to))
}

// Hourly: 24 titik (00–23) untuk melihat jam ramai.
func (c *reportConnection) Hourly(ctx context.Context, from, to time.Time) ([]response.SeriesPoint, error) {
	return collectSeries(c.scoped(ctx, `
		SELECT lpad(h::text, 2, '0'),
			COALESCE(SUM(t.total),0)::bigint,
			COUNT(t.id)
		FROM generate_series(0, 23) h
		LEFT JOIN transactions t ON t.tenant_id = $3 AND EXTRACT(HOUR FROM t.created_at) = h AND t.status='paid'
			AND t.created_at >= $1 AND t.created_at < $2
		GROUP BY h ORDER BY h`, from, to))
}

func (c *reportConnection) ByStation(ctx context.Context, from, to time.Time) ([]response.NamedValue, error) {
	return collectNamed(c.scoped(ctx, `SELECT station_name, SUM(total)::bigint, COUNT(*), COALESCE(SUM(play_seconds),0)::bigint
		FROM transactions WHERE tenant_id=$3 AND status='paid' AND session_id IS NOT NULL AND created_at >= $1 AND created_at < $2
		GROUP BY station_name ORDER BY 2 DESC`, from, to))
}

func (c *reportConnection) ByConsole(ctx context.Context, from, to time.Time) ([]response.NamedValue, error) {
	return collectNamed(c.scoped(ctx, `SELECT st.console_type, SUM(t.total)::bigint, COUNT(*), COALESCE(SUM(t.play_seconds),0)::bigint
		FROM transactions t JOIN sessions s ON s.id = t.session_id AND s.tenant_id = t.tenant_id
		JOIN stations st ON st.id = s.station_id AND st.tenant_id = t.tenant_id
		WHERE t.tenant_id=$3 AND t.status='paid' AND t.created_at >= $1 AND t.created_at < $2
		GROUP BY st.console_type ORDER BY 2 DESC`, from, to))
}

func (c *reportConnection) ByPaymentMethod(ctx context.Context, from, to time.Time) ([]response.NamedValue, error) {
	return collectNamed(c.scoped(ctx, `SELECT payment_method, SUM(total)::bigint, COUNT(*), 0::bigint
		FROM transactions WHERE tenant_id=$3 AND status='paid' AND created_at >= $1 AND created_at < $2
		GROUP BY payment_method ORDER BY 2 DESC`, from, to))
}

func (c *reportConnection) ByCashier(ctx context.Context, from, to time.Time) ([]response.NamedValue, error) {
	return collectNamed(c.scoped(ctx, `SELECT COALESCE(NULLIF(cashier_name,''),'-'), SUM(total)::bigint, COUNT(*), 0::bigint
		FROM transactions WHERE tenant_id=$3 AND status='paid' AND created_at >= $1 AND created_at < $2
		GROUP BY 1 ORDER BY 2 DESC`, from, to))
}

func (c *reportConnection) TopProducts(ctx context.Context, from, to time.Time, limit int) ([]response.NamedValue, error) {
	return collectNamed(c.scoped(ctx, `SELECT i.name, SUM(i.subtotal)::bigint, SUM(i.qty)::bigint, 0::bigint
		FROM transaction_items i JOIN transactions t ON t.id = i.transaction_id AND t.tenant_id = i.tenant_id
		WHERE i.tenant_id=$4 AND i.kind='product' AND t.status='paid' AND t.created_at >= $1 AND t.created_at < $2
		GROUP BY i.name ORDER BY 3 DESC, 2 DESC LIMIT $3`, from, to, limit))
}
