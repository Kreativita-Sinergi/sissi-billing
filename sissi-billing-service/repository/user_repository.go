package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const userColumns = `id, tenant_id, name, username, password_hash, role, is_active, must_change_password, last_login_at, created_at, updated_at, station_scope`

// UserRepository: semua method disaring tenant di ctx, kecuali
// FindByUsername (login memakai username yang unik global) dan TouchLogin.
type UserRepository interface {
	Create(context.Context, entity.User) (entity.User, error)
	Update(context.Context, entity.User) (entity.User, error)
	Delete(context.Context, uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.User, error)
	// FindByUsername mencari di SEMUA tenant (username = id login, unik
	// global). Hanya untuk login & cek ketersediaan username.
	FindByUsername(context.Context, string) (entity.User, error)
	FindAll(context.Context) ([]entity.User, error)
	TouchLogin(context.Context, uuid.UUID) error
	// SetPassword mengganti password; mustChange = wajib ganti saat login
	// berikutnya (password sementara).
	SetPassword(ctx context.Context, id uuid.UUID, hash string, mustChange bool) (entity.User, error)
	SetActive(ctx context.Context, id uuid.UUID, active bool) (entity.User, error)
	// LockActiveIDs: id akun aktif tenant di ctx, dikunci (FOR UPDATE) sampai
	// transaksi selesai — untuk aturan "minimal satu akun aktif".
	LockActiveIDs(ctx context.Context) ([]uuid.UUID, error)
}

type userConnection struct{ db *pgxpool.Pool }

func NewUserRepository(db *pgxpool.Pool) UserRepository { return &userConnection{db: db} }

func scanUser(row pgx.Row) (u entity.User, err error) {
	err = row.Scan(&u.Id, &u.TenantId, &u.Name, &u.Username, &u.PasswordHash, &u.Role, &u.IsActive, &u.MustChangePassword, &u.LastLoginAt, &u.CreatedAt, &u.UpdatedAt, &u.StationScope)
	return
}

func (c *userConnection) Create(ctx context.Context, u entity.User) (entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.User{}, err
	}
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO users (tenant_id, name, username, password_hash, role, is_active, must_change_password, station_scope)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING `+userColumns, tid, u.Name, u.Username, u.PasswordHash, u.Role, u.IsActive, u.MustChangePassword, entity.NormalizeScope(u.StationScope)))
}

func (c *userConnection) Update(ctx context.Context, u entity.User) (entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.User{}, err
	}
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `UPDATE users SET name=$1, username=$2, password_hash=$3, role=$4,
		is_active=$5, station_scope=$8, updated_at=NOW() WHERE id=$6 AND tenant_id=$7 AND deleted_at IS NULL RETURNING `+userColumns,
		u.Name, u.Username, u.PasswordHash, u.Role, u.IsActive, u.Id, tid, entity.NormalizeScope(u.StationScope)))
}

func (c *userConnection) Delete(ctx context.Context, id uuid.UUID) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	return affectedOne(conn(ctx, c.db).Exec(ctx, `UPDATE users SET deleted_at=NOW(), updated_at=NOW()
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *userConnection) FindById(ctx context.Context, id uuid.UUID) (entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.User{}, err
	}
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `SELECT `+userColumns+` FROM users
		WHERE id=$1 AND tenant_id=$2 AND deleted_at IS NULL`, id, tid))
}

func (c *userConnection) FindByUsername(ctx context.Context, username string) (entity.User, error) {
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `SELECT `+userColumns+` FROM users
		WHERE LOWER(username)=LOWER($1) AND deleted_at IS NULL`, username))
}

func (c *userConnection) FindAll(ctx context.Context) ([]entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT `+userColumns+` FROM users WHERE tenant_id=$1 AND deleted_at IS NULL
		ORDER BY role, name`, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.User{}
	for rows.Next() {
		u, err := scanUser(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, u)
	}
	return out, rows.Err()
}

func (c *userConnection) TouchLogin(ctx context.Context, id uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE users SET last_login_at=NOW() WHERE id=$1`, id)
	return err
}

func (c *userConnection) SetPassword(ctx context.Context, id uuid.UUID, hash string, mustChange bool) (entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.User{}, err
	}
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `UPDATE users SET password_hash=$1, must_change_password=$2, updated_at=NOW()
		WHERE id=$3 AND tenant_id=$4 AND deleted_at IS NULL RETURNING `+userColumns, hash, mustChange, id, tid))
}

func (c *userConnection) SetActive(ctx context.Context, id uuid.UUID, active bool) (entity.User, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return entity.User{}, err
	}
	return scanUser(conn(ctx, c.db).QueryRow(ctx, `UPDATE users SET is_active=$1, updated_at=NOW()
		WHERE id=$2 AND tenant_id=$3 AND deleted_at IS NULL RETURNING `+userColumns, active, id, tid))
}

func (c *userConnection) LockActiveIDs(ctx context.Context) ([]uuid.UUID, error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return nil, err
	}
	rows, err := conn(ctx, c.db).Query(ctx, `SELECT id FROM users WHERE tenant_id=$1 AND is_active AND deleted_at IS NULL
		ORDER BY id FOR UPDATE`, tid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []uuid.UUID{}
	for rows.Next() {
		var id uuid.UUID
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		out = append(out, id)
	}
	return out, rows.Err()
}
