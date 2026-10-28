package seeder

import (
	"context"
	"errors"
	"fmt"
	"regexp"
	"strings"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// EnsurePlatformTenant memastikan tenant platform tim Sissi (bukan rental)
// beserta baris pengaturannya ada. Dibuat migrasi 000007; dibuat ulang bila
// tabelnya dikosongkan (mis. di tes).
func EnsurePlatformTenant(ctx context.Context, db *pgxpool.Pool) error {
	if _, err := db.Exec(ctx, `INSERT INTO tenants (id, name, status, trial_ends_at, kind)
		VALUES ($1, 'Sissi (Admin)', 'active', NULL, 'platform') ON CONFLICT (id) DO NOTHING`, entity.PlatformTenantID); err != nil {
		return err
	}
	_, err := db.Exec(ctx, `INSERT INTO settings (tenant_id, business_name) VALUES ($1, 'Sissi (Admin)')
		ON CONFLICT (tenant_id) DO NOTHING`, entity.PlatformTenantID)
	return err
}

// PlatformAdminPasswordLength: panjang password acak akun Admin Sissi.
const PlatformAdminPasswordLength = 20

// PlatformAdminResult: hasil CreatePlatformAdmin. Password hanya untuk
// ditulis ke berkas kredensial; jangan dicetak ke log/terminal.
type PlatformAdminResult struct {
	Username string
	Name     string
	Password string
	// Created: akun baru; false = password akun lama diganti.
	Created bool
}

var platformUsernameRe = regexp.MustCompile(`^[A-Za-z0-9._@-]{3,50}$`)

// ErrPlatformAdminExists: akun sudah ada di tenant platform dan
// --reset-password tidak diminta.
var ErrPlatformAdminExists = errors.New("akun Admin Sissi sudah ada")

// CreatePlatformAdmin (inti perintah `sissi-billing create-platform-admin`)
// membuat akun pemilik di tenant platform dengan password acak kuat, atau —
// bila resetPassword — mengganti password akun yang sudah ada di tenant
// platform (sekaligus mengaktifkannya lagi). Menolak username yang dipakai
// rental mana pun. Tenant platform dipastikan ada lebih dulu.
// password kosong = acak. Password lemah (mis. admin123) diterima sebagai
// password sementara: login berikutnya wajib menggantinya.
func CreatePlatformAdmin(ctx context.Context, db *pgxpool.Pool, username, name string, resetPassword bool, password string) (PlatformAdminResult, error) {
	username = strings.TrimSpace(username)
	name = strings.TrimSpace(name)
	if !platformUsernameRe.MatchString(username) {
		return PlatformAdminResult{}, fmt.Errorf("username %q tidak valid: 3–50 karakter huruf, angka, . _ @ -", username)
	}
	if name == "" {
		name = "Admin Sissi"
	}
	if err := EnsurePlatformTenant(ctx, db); err != nil {
		return PlatformAdminResult{}, fmt.Errorf("tenant platform: %w", err)
	}
	if password == "" {
		password = helper.RandomPassword(PlatformAdminPasswordLength)
	}
	hash, err := helper.HashPassword(password)
	if err != nil {
		return PlatformAdminResult{}, err
	}
	res := PlatformAdminResult{Username: username, Name: name, Password: password}

	tx, err := db.Begin(ctx)
	if err != nil {
		return PlatformAdminResult{}, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	var id, tenant uuid.UUID
	var existingName, existingUsername string
	err = tx.QueryRow(ctx, `SELECT id, tenant_id, name, username FROM users
		WHERE LOWER(username) = LOWER($1) AND deleted_at IS NULL FOR UPDATE`, username).
		Scan(&id, &tenant, &existingName, &existingUsername)
	switch {
	case err == nil && tenant != entity.PlatformTenantID:
		return PlatformAdminResult{}, fmt.Errorf("username %q sudah dipakai akun rental lain; pilih username lain", username)
	case err == nil && !resetPassword:
		return PlatformAdminResult{}, fmt.Errorf("%w: %q (pakai --reset-password untuk membuat password baru)", ErrPlatformAdminExists, existingUsername)
	case err == nil:
		if _, err := tx.Exec(ctx, `UPDATE users SET password_hash = $1, is_active = TRUE, updated_at = NOW() WHERE id = $2`,
			hash, id); err != nil {
			return PlatformAdminResult{}, err
		}
		res.Username, res.Name = existingUsername, existingName
	case errors.Is(err, pgx.ErrNoRows):
		_, err := tx.Exec(ctx, `INSERT INTO users (tenant_id, name, username, password_hash, role, is_active)
			VALUES ($1, $2, $3, $4, $5, TRUE)`, entity.PlatformTenantID, name, username, hash, entity.RoleOwner)
		if repository.IsUniqueViolation(err) {
			return PlatformAdminResult{}, fmt.Errorf("username %q sudah dipakai; pilih username lain", username)
		}
		if err != nil {
			return PlatformAdminResult{}, err
		}
		res.Created = true
	default:
		return PlatformAdminResult{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return PlatformAdminResult{}, err
	}
	return res, nil
}
