package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const ratePlanColumns = `id, name, console_type, price_per_hour, min_minutes, rounding_minutes, is_active, created_at, updated_at`
const packageColumns = `id, name, console_type, duration_minutes, price, is_active, available_days, available_start, available_end, created_at, updated_at`

// PricingRepository mengurus tarif per jam, aturan tarif, dan paket waktu.
// Semua method disaring tenant di ctx.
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
	ReplacePackageItems(ctx context.Context, packageID uuid.UUID, items []entity.PackageItem) error
	FindPackageItems(ctx context.Context, packageIDs []uuid.UUID) (map[uuid.UUID][]entity.PackageItem, error)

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
	err = row.Scan(&p.Id, &p.Name, &p.ConsoleType, &p.DurationMinutes, &p.Price, &p.IsActive, &p.AvailableDays, &p.AvailableStart, &p.AvailableEnd, &p.CreatedAt, &p.UpdatedAt)
	return
}

func (c *pricingConnection) CreateRatePlan(ctx context.Context, r entity.RatePlan) (entity.RatePlan, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.RatePlan{}, err
	}
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO rate_plans (tenant_id, name, console_type, price_per_hour, min_minutes, rounding_minutes, is_active)
		VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING `+ratePlanColumns, tid, r.Name, r.ConsoleType, r.PricePerHour, r.MinMinutes, r.RoundingMinutes, r.IsActive))
}

func (c *pricingConnection) UpdateRatePlan(ctx context.Context, r entity.RatePlan) (entity.RatePlan, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.RatePlan{}, err
	}
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `UPDATE rate_plans SET name=$1, console_type=$2, price_per_hour=$3,
		min_minutes=$4, rounding_minutes=$5, is_active=$6, updated_at=NOW() WHERE id=$7 AND tenant_id=$8 AND deleted_at IS NULL RETURNING `+ratePlanColumns,
		r.Name, r.ConsoleType, r.PricePerHour, r.MinMinutes, r.RoundingMinutes, r.IsActive, r.Id, tid))
}

func (c *pricingConnection) DeleteRatePlan(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	return affectedOne(conn(ctx, c.db).Exec(ctx, `UPDATE rate_plans SET deleted_at=NOW(), is_active=FALSE
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *pricingConnection) FindRatePlan(ctx context.Context, id uuid.UUID) (entity.RatePlan, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.RatePlan{}, err
	}
	return scanRatePlan(conn(ctx, c.db).QueryRow(ctx, `SELECT `+ratePlanColumns+` FROM rate_plans
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

// FindRatePlans juga mengembalikan jumlah stasiun yang memakai tiap tarif.
func (c *pricingConnection) FindRatePlans(ctx context.Context) ([]entity.RatePlan, map[uuid.UUID]int, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, nil, err
	}
	db := conn(ctx, c.db)
	rows, err := db.Query(ctx, `SELECT `+ratePlanColumns+` FROM rate_plans WHERE tenant_id=$1 AND deleted_at IS NULL
		ORDER BY price_per_hour, name`, tid)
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
	crow, err := db.Query(ctx, `SELECT rate_plan_id, COUNT(*) FROM stations WHERE tenant_id=$1 AND deleted_at IS NULL
		GROUP BY rate_plan_id`, tid)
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
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Package{}, err
	}
	return scanPackage(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO packages (tenant_id, name, console_type, duration_minutes, price, is_active, available_days, available_start, available_end)
		VALUES ($1,$2,$3,$4,$5,$6,COALESCE($7::int[],'{}'),$8,$9) RETURNING `+packageColumns, tid, p.Name, p.ConsoleType, p.DurationMinutes, p.Price, p.IsActive, p.AvailableDays, p.AvailableStart, p.AvailableEnd))
}

func (c *pricingConnection) UpdatePackage(ctx context.Context, p entity.Package) (entity.Package, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Package{}, err
	}
	return scanPackage(conn(ctx, c.db).QueryRow(ctx, `UPDATE packages SET name=$1, console_type=$2, duration_minutes=$3,
		price=$4, is_active=$5, available_days=COALESCE($8::int[],'{}'), available_start=$9, available_end=$10,
		updated_at=NOW() WHERE id=$6 AND tenant_id=$7 AND deleted_at IS NULL RETURNING `+packageColumns,
		p.Name, p.ConsoleType, p.DurationMinutes, p.Price, p.IsActive, p.Id, tid, p.AvailableDays, p.AvailableStart, p.AvailableEnd))
}

func (c *pricingConnection) DeletePackage(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	return affectedOne(conn(ctx, c.db).Exec(ctx, `UPDATE packages SET deleted_at=NOW(), is_active=FALSE
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *pricingConnection) FindPackage(ctx context.Context, id uuid.UUID) (entity.Package, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Package{}, err
	}
	p, err := scanPackage(conn(ctx, c.db).QueryRow(ctx, `SELECT `+packageColumns+` FROM packages
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
	if err != nil {
		return p, err
	}
	items, err := c.FindPackageItems(ctx, []uuid.UUID{p.Id})
	if err != nil {
		return p, err
	}
	p.Items = items[p.Id]
	return p, nil
}

func (c *pricingConnection) FindPackages(ctx context.Context, activeOnly bool) ([]entity.Package, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	q := `SELECT ` + packageColumns + ` FROM packages WHERE tenant_id=$1 AND deleted_at IS NULL`
	if activeOnly {
		q += ` AND is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY console_type, duration_minutes`, tid)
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
	if err := rows.Err(); err != nil {
		return nil, err
	}
	ids := make([]uuid.UUID, 0, len(out))
	for _, p := range out {
		ids = append(ids, p.Id)
	}
	itemsByPkg, err := c.FindPackageItems(ctx, ids)
	if err != nil {
		return nil, err
	}
	for i := range out {
		out[i].Items = itemsByPkg[out[i].Id]
	}
	return out, nil
}

func (c *pricingConnection) ReplacePackageItems(ctx context.Context, packageID uuid.UUID, items []entity.PackageItem) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	db := conn(ctx, c.db)
	if _, err := db.Exec(ctx, `DELETE FROM package_items WHERE tenant_id=$1 AND package_id=$2`, tid, packageID); err != nil {
		return err
	}
	for _, it := range items {
		if _, err := db.Exec(ctx, `INSERT INTO package_items (tenant_id, package_id, product_id, qty) VALUES ($1,$2,$3,$4)`,
			tid, packageID, it.ProductId, it.Qty); err != nil {
			return err
		}
	}
	return nil
}

func (c *pricingConnection) FindPackageItems(ctx context.Context, packageIDs []uuid.UUID) (map[uuid.UUID][]entity.PackageItem, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID][]entity.PackageItem{}
	if len(packageIDs) == 0 {
		return out, nil
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT pi.id, pi.package_id, pi.product_id, COALESCE(p.name, ''), COALESCE(p.price, 0), pi.qty
		FROM package_items pi
		LEFT JOIN products p ON p.id = pi.product_id AND p.tenant_id = pi.tenant_id
		WHERE pi.tenant_id=$1 AND pi.package_id = ANY($2)
		ORDER BY p.name, pi.id`, tid, packageIDs)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var it entity.PackageItem
		if err := rows.Scan(&it.Id, &it.PackageId, &it.ProductId, &it.ProductName, &it.ProductPrice, &it.Qty); err != nil {
			return nil, err
		}
		out[it.PackageId] = append(out[it.PackageId], it)
	}
	return out, rows.Err()
}

const ruleColumns = `id, rate_plan_id, name, days, start_minute, end_minute, price_per_hour, is_active, created_at`

func scanRule(row pgx.Row) (r entity.RateRule, err error) {
	err = row.Scan(&r.Id, &r.RatePlanId, &r.Name, &r.Days, &r.StartMinute, &r.EndMinute, &r.PricePerHour, &r.IsActive, &r.CreatedAt)
	return
}

// CreateRule: rate plan harus milik tenant yang sama (FK komposit menolak
// bila tidak).
func (c *pricingConnection) CreateRule(ctx context.Context, r entity.RateRule) (entity.RateRule, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.RateRule{}, err
	}
	return scanRule(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO rate_rules (tenant_id, rate_plan_id, name, days, start_minute, end_minute, price_per_hour, is_active)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING `+ruleColumns, tid, r.RatePlanId, r.Name, r.Days, r.StartMinute, r.EndMinute, r.PricePerHour, r.IsActive))
}

func (c *pricingConnection) UpdateRule(ctx context.Context, r entity.RateRule) (entity.RateRule, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.RateRule{}, err
	}
	return scanRule(conn(ctx, c.db).QueryRow(ctx, `UPDATE rate_rules SET name=$1, days=$2, start_minute=$3, end_minute=$4,
		price_per_hour=$5, is_active=$6 WHERE id=$7 AND tenant_id=$8 RETURNING `+ruleColumns,
		r.Name, r.Days, r.StartMinute, r.EndMinute, r.PricePerHour, r.IsActive, r.Id, tid))
}

func (c *pricingConnection) DeleteRule(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	return affectedOne(conn(ctx, c.db).Exec(ctx, `DELETE FROM rate_rules WHERE id=$1 AND tenant_id=$2`, id, tid))
}

func (c *pricingConnection) FindRules(ctx context.Context, activeOnly bool) (map[uuid.UUID][]entity.RateRule, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	q := `SELECT ` + ruleColumns + ` FROM rate_rules WHERE tenant_id=$1`
	if activeOnly {
		q += ` AND is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY start_minute`, tid)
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
