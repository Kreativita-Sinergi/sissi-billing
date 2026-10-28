package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const ratePlanColumns = `id, name, console_type, price_per_hour, min_minutes, rounding_minutes, is_active, created_at, updated_at`
const packageColumns = `id, name, console_type, duration_minutes, price, is_active, created_at, updated_at`

// PricingRepository mengurus tarif per jam dan paket waktu.
type PricingRepository interface {
	CreateRatePlan(context.Context, entity.RatePlan) (entity.RatePlan, error)
	UpdateRatePlan(context.Context, entity.RatePlan) (entity.RatePlan, error)
	DeleteRatePlan(context.Context, uuid.UUID) error
	FindRatePlan(context.Context, uuid.UUID) (entity.RatePlan, error)
	FindRatePlans(context.Context) ([]entity.RatePlan, map[uuid.UUID]int, error)

	CreatePackage(context.Context, entity.Package) (entity.Package, error)
	UpdatePackage(context.Context, entity.Package) (entity.Package, error)
	DeletePackage(context.Context, uuid.UUID) error
	FindPackage(context.Context, uuid.UUID) (entity.Package, error)
	FindPackages(ctx context.Context, activeOnly bool) ([]entity.Package, error)

	CreateRule(context.Context, entity.RateRule) (entity.RateRule, error)
	UpdateRule(context.Context, entity.RateRule) (entity.RateRule, error)
	DeleteRule(context.Context, uuid.UUID) error
	// FindRules: semua aturan, dikelompokkan per rate plan.
	FindRules(ctx context.Context, activeOnly bool) (map[uuid.UUID][]entity.RateRule, error)
}

type pricingConnection struct{ db *pgxpool.Pool }

func NewPricingRepository(db *pgxpool.Pool) PricingRepository { return &pricingConnection{db: db} }

func scanRatePlan(row pgx.Row) (r entity.RatePlan, err error) {
	err = row.Scan(&r.Id, &r.Name, &r.ConsoleType, &r.PricePerHour, &r.MinMinutes, &r.RoundingMinutes, &r.IsActive, &r.CreatedAt, &r.UpdatedAt)
	return
}

func scanPackage(row pgx.Row) (p entity.Package, err error) {
	err = row.Scan(&p.Id, &p.Name, &p.ConsoleType, &p.DurationMinutes, &p.Price, &p.IsActive, &p.CreatedAt, &p.UpdatedAt)
	return
}

func (c *pricingConnection) CreateRatePlan(ctx context.Context, r entity.RatePlan) (entity.RatePlan, error) {
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO rate_plans (name, console_type, price_per_hour, min_minutes, rounding_minutes, is_active)
		VALUES ($1,$2,$3,$4,$5,$6) RETURNING `+ratePlanColumns, r.Name, r.ConsoleType, r.PricePerHour, r.MinMinutes, r.RoundingMinutes, r.IsActive))
}

func (c *pricingConnection) UpdateRatePlan(ctx context.Context, r entity.RatePlan) (entity.RatePlan, error) {
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `UPDATE rate_plans SET name=$1, console_type=$2, price_per_hour=$3,
		min_minutes=$4, rounding_minutes=$5, is_active=$6, updated_at=NOW() WHERE id=$7 AND deleted_at IS NULL RETURNING `+ratePlanColumns,
		r.Name, r.ConsoleType, r.PricePerHour, r.MinMinutes, r.RoundingMinutes, r.IsActive, r.Id))
}

func (c *pricingConnection) DeleteRatePlan(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE rate_plans SET deleted_at=NOW(), is_active=FALSE WHERE id=$1`, id)
	return err
}

func (c *pricingConnection) FindRatePlan(ctx context.Context, id uuid.UUID) (entity.RatePlan, error) {
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `SELECT `+ratePlanColumns+` FROM rate_plans WHERE id=$1 AND deleted_at IS NULL`, id))
}

// FindRatePlans juga mengembalikan jumlah stasiun yang memakai tiap tarif.
func (c *pricingConnection) FindRatePlans(ctx context.Context) ([]entity.RatePlan, map[uuid.UUID]int, error) {
	db := conn(ctx, c.db)
	rows, err := db.Query(ctx, `SELECT `+ratePlanColumns+` FROM rate_plans WHERE deleted_at IS NULL ORDER BY price_per_hour, name`)
	if err != nil {
		return nil, nil, err
	}
	defer rows.Close()
	out := []entity.RatePlan{}
	for rows.Next() {
		r, err := scanRatePlan(rows)
		if err != nil {
			return nil, nil, err
		}
		out = append(out, r)
	}
	if err := rows.Err(); err != nil {
		return nil, nil, err
	}
	counts := map[uuid.UUID]int{}
	crow, err := db.Query(ctx, `SELECT rate_plan_id, COUNT(*) FROM stations WHERE deleted_at IS NULL GROUP BY rate_plan_id`)
	if err != nil {
		return nil, nil, err
	}
	defer crow.Close()
	for crow.Next() {
		var id uuid.UUID
		var n int
		if err := crow.Scan(&id, &n); err != nil {
			return nil, nil, err
		}
		counts[id] = n
	}
	return out, counts, crow.Err()
}

func (c *pricingConnection) CreatePackage(ctx context.Context, p entity.Package) (entity.Package, error) {
	return scanPackage(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO packages (name, console_type, duration_minutes, price, is_active)
		VALUES ($1,$2,$3,$4,$5) RETURNING `+packageColumns, p.Name, p.ConsoleType, p.DurationMinutes, p.Price, p.IsActive))
}

func (c *pricingConnection) UpdatePackage(ctx context.Context, p entity.Package) (entity.Package, error) {
	return scanPackage(conn(ctx, c.db).QueryRow(ctx, `UPDATE packages SET name=$1, console_type=$2, duration_minutes=$3,
		price=$4, is_active=$5, updated_at=NOW() WHERE id=$6 AND deleted_at IS NULL RETURNING `+packageColumns,
		p.Name, p.ConsoleType, p.DurationMinutes, p.Price, p.IsActive, p.Id))
}

func (c *pricingConnection) DeletePackage(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE packages SET deleted_at=NOW(), is_active=FALSE WHERE id=$1`, id)
	return err
}

func (c *pricingConnection) FindPackage(ctx context.Context, id uuid.UUID) (entity.Package, error) {
	return scanPackage(conn(ctx, c.db).QueryRow(ctx, `SELECT `+packageColumns+` FROM packages WHERE id=$1 AND deleted_at IS NULL`, id))
}

func (c *pricingConnection) FindPackages(ctx context.Context, activeOnly bool) ([]entity.Package, error) {
	q := `SELECT ` + packageColumns + ` FROM packages WHERE deleted_at IS NULL`
	if activeOnly {
		q += ` AND is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY console_type, duration_minutes`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Package{}
	for rows.Next() {
		p, err := scanPackage(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

const ruleColumns = `id, rate_plan_id, name, days, start_minute, end_minute, price_per_hour, is_active, created_at`

func scanRule(row pgx.Row) (r entity.RateRule, err error) {
	err = row.Scan(&r.Id, &r.RatePlanId, &r.Name, &r.Days, &r.StartMinute, &r.EndMinute, &r.PricePerHour, &r.IsActive, &r.CreatedAt)
	return
}

func (c *pricingConnection) CreateRule(ctx context.Context, r entity.RateRule) (entity.RateRule, error) {
	return scanRule(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO rate_rules (rate_plan_id, name, days, start_minute, end_minute, price_per_hour, is_active)
		VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING `+ruleColumns, r.RatePlanId, r.Name, r.Days, r.StartMinute, r.EndMinute, r.PricePerHour, r.IsActive))
}

func (c *pricingConnection) UpdateRule(ctx context.Context, r entity.RateRule) (entity.RateRule, error) {
	return scanRule(conn(ctx, c.db).QueryRow(ctx, `UPDATE rate_rules SET name=$1, days=$2, start_minute=$3, end_minute=$4,
		price_per_hour=$5, is_active=$6 WHERE id=$7 RETURNING `+ruleColumns, r.Name, r.Days, r.StartMinute, r.EndMinute, r.PricePerHour, r.IsActive, r.Id))
}

func (c *pricingConnection) DeleteRule(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `DELETE FROM rate_rules WHERE id=$1`, id)
	return err
}

func (c *pricingConnection) FindRules(ctx context.Context, activeOnly bool) (map[uuid.UUID][]entity.RateRule, error) {
	q := `SELECT ` + ruleColumns + ` FROM rate_rules`
	if activeOnly {
		q += ` WHERE is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY start_minute`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[uuid.UUID][]entity.RateRule{}
	for rows.Next() {
		r, err := scanRule(rows)
		if err != nil {
			return nil, err
		}
		out[r.RatePlanId] = append(out[r.RatePlanId], r)
	}
	return out, rows.Err()
}
