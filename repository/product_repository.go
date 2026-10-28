package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const productColumns = `id, name, category, price, stock, is_active, created_at, updated_at`

// ProductRepository: menu F&B. Semua method disaring tenant di ctx.
type ProductRepository interface {
	Create(context.Context, entity.Product) (entity.Product, error)
	Update(context.Context, entity.Product) (entity.Product, error)
	Delete(context.Context, uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.Product, error)
	// FindForUpdate mengunci baris produk di dalam transaksi.
	FindForUpdate(context.Context, uuid.UUID) (entity.Product, error)
	FindAll(ctx context.Context, activeOnly bool) ([]entity.Product, error)
	// AdjustStock menambah (delta > 0) atau mengurangi stok. Produk tanpa
	// hitungan stok (stock NULL) tidak berubah.
	AdjustStock(ctx context.Context, id uuid.UUID, delta int) error
	SoldToday(context.Context) (map[uuid.UUID]int, error)
}

type productConnection struct{ db *pgxpool.Pool }

func NewProductRepository(db *pgxpool.Pool) ProductRepository { return &productConnection{db: db} }

func scanProduct(row pgx.Row) (p entity.Product, err error) {
	err = row.Scan(&p.Id, &p.Name, &p.Category, &p.Price, &p.Stock, &p.IsActive, &p.CreatedAt, &p.UpdatedAt)
	return
}

func (c *productConnection) Create(ctx context.Context, p entity.Product) (entity.Product, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Product{}, err
	}
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO products (tenant_id, name, category, price, stock, is_active)
		VALUES ($1,$2,$3,$4,$5,$6) RETURNING `+productColumns, tid, p.Name, p.Category, p.Price, p.Stock, p.IsActive))
}

func (c *productConnection) Update(ctx context.Context, p entity.Product) (entity.Product, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Product{}, err
	}
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `UPDATE products SET name=$1, category=$2, price=$3, stock=$4, is_active=$5,
		updated_at=NOW() WHERE id=$6 AND tenant_id=$7 AND deleted_at IS NULL RETURNING `+productColumns,
		p.Name, p.Category, p.Price, p.Stock, p.IsActive, p.Id, tid))
}

func (c *productConnection) Delete(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	return affectedOne(conn(ctx, c.db).Exec(ctx, `UPDATE products SET deleted_at=NOW(), is_active=FALSE
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *productConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Product, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Product{}, err
	}
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `SELECT `+productColumns+` FROM products
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *productConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Product, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.Product{}, err
	}
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `SELECT `+productColumns+` FROM products
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL FOR UPDATE`, id, tid))
}

func (c *productConnection) FindAll(ctx context.Context, activeOnly bool) ([]entity.Product, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	q := `SELECT ` + productColumns + ` FROM products WHERE tenant_id=$1 AND deleted_at IS NULL`
	if activeOnly {
		q += ` AND is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY category, name`, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Product{}
	for rows.Next() {
		p, err := scanProduct(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func (c *productConnection) AdjustStock(ctx context.Context, id uuid.UUID, delta int) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `UPDATE products SET stock = stock + $1, updated_at=NOW()
		WHERE id=$2 AND tenant_id=$3 AND stock IS NOT NULL`, delta, id, tid)
	return err
}

func (c *productConnection) SoldToday(ctx context.Context) (map[uuid.UUID]int, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT i.product_id, SUM(i.qty) FROM transaction_items i
		JOIN transactions t ON t.id = i.transaction_id AND t.tenant_id = i.tenant_id
		WHERE i.tenant_id=$1 AND i.kind='product' AND t.status='paid' AND t.created_at >= date_trunc('day', NOW())
		GROUP BY i.product_id`, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[uuid.UUID]int{}
	for rows.Next() {
		var id uuid.UUID
		var n int
		if err := rows.Scan(&id, &n); err != nil {
			return nil, err
		}
		out[id] = n
	}
	return out, rows.Err()
}
