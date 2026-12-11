package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const memberColumns = `id, code, name, phone, balance, loyalty_points, note, is_active, created_at, updated_at, time_minutes`
const ledgerColumns = `id, member_id, type, amount, bonus, balance_after, payment_method, paid, transaction_id, shift_id, note, user_name, created_at`
const pointLedgerColumns = `id, member_id, transaction_id, delta, balance_after, kind, note, user_name, created_at`

// MemberRepository: member, saldo, dan mutasinya. Semua method disaring
// tenant di ctx.
type MemberRepository interface {
	Create(context.Context, entity.Member) (entity.Member, error)
	Update(context.Context, entity.Member) (entity.Member, error)
	Delete(context.Context, uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.Member, error)
	FindForUpdate(context.Context, uuid.UUID) (entity.Member, error)
	Find(ctx context.Context, search string, limit int) ([]entity.Member, error)
	Stats(context.Context, []uuid.UUID) (map[uuid.UUID]entity.MemberStats, error)
	NextCode(context.Context) (string, error)

	// ApplyLedger mengubah saldo dan mencatat mutasinya; panggil di dalam
	// transaksi setelah FindForUpdate.
	ApplyLedger(ctx context.Context, m entity.Member, l entity.MemberLedger) (entity.MemberLedger, error)
	FindLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberLedger, error)
	FindLedgerByTransaction(ctx context.Context, transactionID uuid.UUID) (entity.MemberLedger, error)
	// ShiftTopups: total isi ulang saldo per metode bayar di sebuah shift.
	ShiftTopups(ctx context.Context, shiftID uuid.UUID) (map[string]int64, error)

	// ApplyPoints mengubah loyalty_points dan mencatat di member_point_ledger.
	ApplyPoints(ctx context.Context, m entity.Member, l entity.MemberPointLedger) (entity.MemberPointLedger, error)
	FindPointLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberPointLedger, error)

	// ApplyTime mengubah saldo waktu (members.time_minutes = l.BalanceAfter)
	// dan mencatat mutasinya; panggil di dalam transaksi setelah FindForUpdate.
	ApplyTime(ctx context.Context, memberID uuid.UUID, l entity.MemberTimeLedger) (entity.MemberTimeLedger, error)
	FindTimeLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberTimeLedger, error)
}

type memberConnection struct{ db *pgxpool.Pool }

func NewMemberRepository(db *pgxpool.Pool) MemberRepository { return &memberConnection{db: db} }

func scanMember(row pgx.Row) (m entity.Member, err error) {
	err = row.Scan(&m.Id, &m.Code, &m.Name, &m.Phone, &m.Balance, &m.LoyaltyPoints, &m.Note, &m.IsActive, &m.CreatedAt, &m.UpdatedAt, &m.TimeMinutes)
	return
}

func scanPointLedger(row pgx.Row) (l entity.MemberPointLedger, err error) {
	err = row.Scan(&l.Id, &l.MemberId, &l.TransactionId, &l.Delta, &l.BalanceAfter, &l.Kind, &l.Note, &l.UserName, &l.CreatedAt)
	return
}

func scanLedger(row pgx.Row) (l entity.MemberLedger, err error) {
	err = row.Scan(&l.Id, &l.MemberId, &l.Type, &l.Amount, &l.Bonus, &l.BalanceAfter, &l.PaymentMethod, &l.Paid,
		&l.TransactionId, &l.ShiftId, &l.Note, &l.UserName, &l.CreatedAt)
	return
}

func (c *memberConnection) Create(ctx context.Context, m entity.Member) (entity.Member, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Member{}, err
	}
	return scanMember(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO members (tenant_id, code, name, phone, note, is_active)
		VALUES ($1,$2,$3,$4,$5,$6) RETURNING `+memberColumns, tid, m.Code, m.Name, m.Phone, m.Note, m.IsActive))
}

func (c *memberConnection) Update(ctx context.Context, m entity.Member) (entity.Member, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Member{}, err
	}
	return scanMember(conn(ctx, c.db).QueryRow(ctx, `UPDATE members SET code=$1, name=$2, phone=$3, note=$4, is_active=$5,
		updated_at=NOW() WHERE id=$6 AND tenant_id=$7 AND deleted_at IS NULL RETURNING `+memberColumns,
		m.Code, m.Name, m.Phone, m.Note, m.IsActive, m.Id, tid))
}

func (c *memberConnection) Delete(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE members SET deleted_at=NOW(), is_active=FALSE WHERE id=$1 AND tenant_id=$2`, id, tid)
	return err
}

func (c *memberConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Member, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Member{}, err
	}
	return scanMember(conn(ctx, c.db).QueryRow(ctx, `SELECT `+memberColumns+` FROM members
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *memberConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Member, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Member{}, err
	}
	return scanMember(conn(ctx, c.db).QueryRow(ctx, `SELECT `+memberColumns+` FROM members
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL FOR UPDATE`, id, tid))
}

func (c *memberConnection) Find(ctx context.Context, search string, limit int) ([]entity.Member, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+memberColumns+` FROM members WHERE tenant_id=$3 AND deleted_at IS NULL
		AND ($1 = '' OR name ILIKE '%'||$1||'%' OR code ILIKE '%'||$1||'%' OR phone ILIKE '%'||$1||'%')
		ORDER BY name LIMIT $2`, search, limit, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Member{}
	for rows.Next() {
		m, err := scanMember(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, m)
	}
	return out, rows.Err()
}

func (c *memberConnection) Stats(ctx context.Context, ids []uuid.UUID) (map[uuid.UUID]entity.MemberStats, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID]entity.MemberStats{}
	if len(ids) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT member_id, COUNT(*), COALESCE(SUM(total),0), MAX(created_at)
		FROM transactions WHERE tenant_id=$2 AND status='paid' AND member_id = ANY($1) GROUP BY member_id`, ids, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var id uuid.UUID
		var s entity.MemberStats
		if err := rows.Scan(&id, &s.Visits, &s.TotalSpent, &s.LastVisit); err != nil {
			return nil, err
		}
		out[id] = s
	}
	return out, rows.Err()
}

func (c *memberConnection) NextCode(ctx context.Context) (string, error) {
	value, err := nextCounter(ctx, c.db, "MEMBER")
	return "M" + leftPad(value, 4), err
}

func leftPad(v int64, width int) string {
	s := itoa(int(v))
	for len(s) < width {
		s = "0" + s
	}
	return s
}

func (c *memberConnection) ApplyLedger(ctx context.Context, m entity.Member, l entity.MemberLedger) (entity.MemberLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return l, err
	}
	db := conn(ctx, c.db)
	tag, err := db.Exec(ctx, `UPDATE members SET balance=$1, updated_at=NOW() WHERE id=$2 AND tenant_id=$3`, l.BalanceAfter, m.Id, tid)
	if err != nil {
		return l, err
	}
	if tag.RowsAffected() != 1 {
		return l, pgx.ErrNoRows
	}
	return scanLedger(db.QueryRow(ctx, `INSERT INTO member_ledger (tenant_id, member_id, type, amount, bonus, balance_after, payment_method,
		paid, transaction_id, shift_id, note, user_name)
		VALUES ($11,$1,$2,$3,$4,$5,$6,$7,$8,(SELECT id FROM shifts WHERE tenant_id=$11 AND status='open' LIMIT 1),$9,$10) RETURNING `+ledgerColumns,
		m.Id, l.Type, l.Amount, l.Bonus, l.BalanceAfter, l.PaymentMethod, l.Paid, l.TransactionId, l.Note, l.UserName, tid))
}

func (c *memberConnection) FindLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+ledgerColumns+` FROM member_ledger WHERE member_id=$1 AND tenant_id=$3
		ORDER BY created_at DESC LIMIT $2`, memberID, limit, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.MemberLedger{}
	for rows.Next() {
		l, err := scanLedger(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, l)
	}
	return out, rows.Err()
}

func (c *memberConnection) FindLedgerByTransaction(ctx context.Context, transactionID uuid.UUID) (entity.MemberLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.MemberLedger{}, err
	}
	return scanLedger(conn(ctx, c.db).QueryRow(ctx, `SELECT `+ledgerColumns+` FROM member_ledger
		WHERE transaction_id=$1 AND tenant_id=$2 AND type='payment'`, transactionID, tid))
}

func (c *memberConnection) ShiftTopups(ctx context.Context, shiftID uuid.UUID) (map[string]int64, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT payment_method, COALESCE(SUM(paid),0) FROM member_ledger
		WHERE shift_id=$1 AND tenant_id=$2 AND type='topup' GROUP BY payment_method`, shiftID, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[string]int64{}
	for rows.Next() {
		var method string
		var sum int64
		if err := rows.Scan(&method, &sum); err != nil {
			return nil, err
		}
		out[method] = sum
	}
	return out, rows.Err()
}

func (c *memberConnection) ApplyPoints(ctx context.Context, m entity.Member, l entity.MemberPointLedger) (entity.MemberPointLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return l, err
	}
	db := conn(ctx, c.db)
	tag, err := db.Exec(ctx, `UPDATE members SET loyalty_points=$1, updated_at=NOW() WHERE id=$2 AND tenant_id=$3`, l.BalanceAfter, m.Id, tid)
	if err != nil {
		return l, err
	}
	if tag.RowsAffected() != 1 {
		return l, pgx.ErrNoRows
	}
	return scanPointLedger(db.QueryRow(ctx, `INSERT INTO member_point_ledger (tenant_id, member_id, transaction_id, delta, balance_after, kind, note, user_name)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING `+pointLedgerColumns,
		tid, m.Id, l.TransactionId, l.Delta, l.BalanceAfter, l.Kind, l.Note, l.UserName))
}

func (c *memberConnection) FindPointLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberPointLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+pointLedgerColumns+` FROM member_point_ledger
		WHERE member_id=$1 AND tenant_id=$3 ORDER BY created_at DESC LIMIT $2`, memberID, limit, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.MemberPointLedger{}
	for rows.Next() {
		l, err := scanPointLedger(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, l)
	}
	return out, rows.Err()
}

const timeLedgerColumns = `id, member_id, kind, delta_minutes, balance_after, transaction_id, session_id, note, user_name, created_at`

func scanTimeLedger(row pgx.Row) (l entity.MemberTimeLedger, err error) {
	err = row.Scan(&l.Id, &l.MemberId, &l.Kind, &l.DeltaMinutes, &l.BalanceAfter, &l.TransactionId, &l.SessionId, &l.Note, &l.UserName, &l.CreatedAt)
	return
}

func (c *memberConnection) ApplyTime(ctx context.Context, memberID uuid.UUID, l entity.MemberTimeLedger) (entity.MemberTimeLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.MemberTimeLedger{}, err
	}
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `UPDATE members SET time_minutes=$1, updated_at=NOW() WHERE id=$2 AND tenant_id=$3`,
		l.BalanceAfter, memberID, tid); err != nil {
		return entity.MemberTimeLedger{}, err
	}
	return scanTimeLedger(db.QueryRow(ctx, `INSERT INTO member_time_ledger (tenant_id, member_id, kind, delta_minutes, balance_after,
		transaction_id, session_id, note, user_name) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING `+timeLedgerColumns,
		tid, memberID, l.Kind, l.DeltaMinutes, l.BalanceAfter, l.TransactionId, l.SessionId, l.Note, l.UserName))
}

func (c *memberConnection) FindTimeLedger(ctx context.Context, memberID uuid.UUID, limit int) ([]entity.MemberTimeLedger, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+timeLedgerColumns+` FROM member_time_ledger
		WHERE member_id=$1 AND tenant_id=$2 ORDER BY created_at DESC LIMIT $3`, memberID, tid, limit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.MemberTimeLedger{}
	for rows.Next() {
		l, err := scanTimeLedger(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, l)
	}
	return out, rows.Err()
}
