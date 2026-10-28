package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const productColumns = `id, name, category, price, stock, is_active, created_at, updated_at`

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
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO products (name, category, price, stock, is_active)
		VALUES ($1,$2,$3,$4,$5) RETURNING `+productColumns, p.Name, p.Category, p.Price, p.Stock, p.IsActive))
}

func (c *productConnection) Update(ctx context.Context, p entity.Product) (entity.Product, error) {
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `UPDATE products SET name=$1, category=$2, price=$3, stock=$4, is_active=$5,
		updated_at=NOW() WHERE id=$6 AND deleted_at IS NULL RETURNING `+productColumns, p.Name, p.Category, p.Price, p.Stock, p.IsActive, p.Id))
}

func (c *productConnection) Delete(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE products SET deleted_at=NOW(), is_active=FALSE WHERE id=$1`, id)
	return err
}

func (c *productConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Product, error) {
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `SELECT `+productColumns+` FROM products WHERE id=$1 AND deleted_at IS NULL`, id))
}

func (c *productConnection) FindForUpdate(ctx context.Context, id uuid.UUID) (entity.Product, error) {
	return scanProduct(conn(ctx, c.db).QueryRow(ctx, `SELECT `+productColumns+` FROM products WHERE id=$1 AND deleted_at IS NULL FOR UPDATE`, id))
}

func (c *productConnection) FindAll(ctx context.Context, activeOnly bool) ([]entity.Product, error) {
	q := `SELECT ` + productColumns + ` FROM products WHERE deleted_at IS NULL`
	if activeOnly {
		q += ` AND is_active`
	}
	rows, err := conn(ctx, c.db).Query(ctx, q+` ORDER BY category, name`)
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
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE products SET stock = stock + $1, updated_at=NOW() WHERE id=$2 AND stock IS NOT NULL`, delta, id)
	return err
}

func (c *productConnection) SoldToday(ctx context.Context) (map[uuid.UUID]int, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT i.product_id, SUM(i.qty) FROM transaction_items i
		JOIN transactions t ON t.id = i.transaction_id
		WHERE i.kind='product' AND t.status='paid' AND t.created_at >= date_trunc('day', NOW())
		GROUP BY i.product_id`)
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
