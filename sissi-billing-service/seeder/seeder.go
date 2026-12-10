// Package seeder mengisi data awal saat database masih kosong: akun
// pemilik & kasir, tarif, paket, stasiun, dan menu F&B contoh — semuanya di
// tenant bawaan (entity.DefaultTenantID). Rental lain mendaftar sendiri lewat
// POST /auth/register.
package seeder

import (
	"context"
	"fmt"
	"log"
	"os"

	"sissi-billing/entity"
	"sissi-billing/helper"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
)

func Run(ctx context.Context, db *pgxpool.Pool) {
	// Tenant bawaan dibuat migrasi 000006; dibuat ulang bila tabelnya
	// dikosongkan (mis. di tes).
	if _, err := db.Exec(ctx, `INSERT INTO tenants (id, name, status) VALUES ($1, 'Sissi Game Center', 'active')
		ON CONFLICT (id) DO NOTHING`, entity.DefaultTenantID); err != nil {
		log.Printf("⚠️ Seeder: tenant bawaan: %v", err)
		return
	}
	if err := EnsurePlatformTenant(ctx, db); err != nil {
		log.Printf("⚠️ Seeder: tenant platform: %v", err)
		return
	}
	// Akun Admin Sissi (tenant platform) tidak dihitung: database yang baru
	// berisi akun admin platform tetap mendapat data awal rental bawaan.
	var users int
	if err := db.QueryRow(ctx, `SELECT COUNT(*) FROM users WHERE tenant_id <> $1`, entity.PlatformTenantID).Scan(&users); err != nil || users > 0 {
		return
	}
	if err := seed(ctx, db); err != nil {
		log.Printf("⚠️ Seeder gagal: %v", err)
		return
	}
	if os.Getenv("SEED_OWNER_PASSWORD") != "" {
		log.Println("🌱 Data awal dibuat. Akun: admin (pemilik) & kasir — password dari SEED_*_PASSWORD")
	} else {
		log.Println("🌱 Data awal dibuat. Login pemilik: admin / admin123 · kasir: kasir / kasir123")
	}
}

func seed(ctx context.Context, db *pgxpool.Pool) error {
	tx, err := db.Begin(ctx)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback(ctx) }()
	tid := entity.DefaultTenantID

	// Server di internet: isi SEED_OWNER_PASSWORD / SEED_KASIR_PASSWORD supaya
	// akun awal tidak memakai password bawaan yang mudah ditebak.
	for _, u := range []struct{ name, username, password, role string }{
		{"Pemilik", "admin", envOr("SEED_OWNER_PASSWORD", "admin123"), "owner"},
		{"Kasir", "kasir", envOr("SEED_KASIR_PASSWORD", "kasir123"), "kasir"},
	} {
		hash, err := helper.HashPassword(u.password)
		if err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `INSERT INTO users (tenant_id, name, username, password_hash, role) VALUES ($1,$2,$3,$4,$5)`,
			tid, u.name, u.username, hash, u.role); err != nil {
			return err
		}
	}
	if _, err := tx.Exec(ctx, `INSERT INTO settings (tenant_id, business_name, address, phone)
		VALUES ($1, 'Sissi Game Center', 'Jl. Merdeka No. 10', '0812-0000-0000') ON CONFLICT (tenant_id) DO NOTHING`, tid); err != nil {
		return err
	}

	plans := map[string]uuid.UUID{}
	for _, p := range []struct {
		name, console    string
		price            int64
		minMin, rounding int
	}{
		{"Reguler PS3", "PS3", 5000, 30, 5},
		{"Reguler PS4", "PS4", 8000, 30, 5},
		{"Reguler PS5", "PS5", 12000, 30, 5},
		{"VIP PS5", "PS5", 18000, 60, 15},
	} {
		var id uuid.UUID
		if err := tx.QueryRow(ctx, `INSERT INTO rate_plans (tenant_id, name, console_type, price_per_hour, min_minutes, rounding_minutes)
			VALUES ($1,$2,$3,$4,$5,$6) RETURNING id`, tid, p.name, p.console, p.price, p.minMin, p.rounding).Scan(&id); err != nil {
			return err
		}
		plans[p.name] = id
	}

	for _, p := range []struct {
		name, console string
		minutes       int
		price         int64
	}{
		{"1 Jam", "PS3", 60, 5000}, {"3 Jam Hemat", "PS3", 180, 13000},
		{"1 Jam", "PS4", 60, 8000}, {"2 Jam", "PS4", 120, 15000}, {"3 Jam Hemat", "PS4", 180, 21000}, {"5 Jam Puas", "PS4", 300, 33000},
		{"1 Jam", "PS5", 60, 12000}, {"2 Jam", "PS5", 120, 23000}, {"3 Jam Hemat", "PS5", 180, 32000}, {"5 Jam Puas", "PS5", 300, 50000},
		{"Paket Malam (6 Jam)", "", 360, 45000},
	} {
		if _, err := tx.Exec(ctx, `INSERT INTO packages (tenant_id, name, console_type, duration_minutes, price) VALUES ($1,$2,$3,$4,$5)`,
			tid, p.name, p.console, p.minutes, p.price); err != nil {
			return err
		}
	}

	stations := []struct{ code, name, console, plan string }{
		{"TV01", "TV 01", "PS4", "Reguler PS4"}, {"TV02", "TV 02", "PS4", "Reguler PS4"},
		{"TV03", "TV 03", "PS4", "Reguler PS4"}, {"TV04", "TV 04", "PS4", "Reguler PS4"},
		{"TV05", "TV 05", "PS5", "Reguler PS5"}, {"TV06", "TV 06", "PS5", "Reguler PS5"},
		{"TV07", "TV 07", "PS3", "Reguler PS3"}, {"VIP1", "VIP Room 1", "PS5", "VIP PS5"},
	}
	for i, s := range stations {
		if _, err := tx.Exec(ctx, `INSERT INTO stations (tenant_id, code, name, console_type, rate_plan_id, sort_order) VALUES ($1,$2,$3,$4,$5,$6)`,
			tid, s.code, s.name, s.console, plans[s.plan], i+1); err != nil {
			return fmt.Errorf("stasiun %s: %w", s.code, err)
		}
	}

	stock := func(n int) *int { return &n }
	for _, p := range []struct {
		name, category string
		price          int64
		stock          *int
	}{
		{"Indomie Goreng", "Makanan", 8000, stock(48)}, {"Indomie Kuah Telur", "Makanan", 10000, stock(40)},
		{"Nasi Goreng", "Makanan", 15000, nil}, {"Roti Bakar Coklat", "Makanan", 12000, nil},
		{"Kentang Goreng", "Snack", 10000, stock(30)}, {"Chitato", "Snack", 10000, stock(24)}, {"Taro", "Snack", 6000, stock(24)},
		{"Es Teh Manis", "Minuman", 4000, nil}, {"Kopi Susu", "Minuman", 6000, nil}, {"Teh Botol", "Minuman", 5000, stock(36)},
		{"Air Mineral", "Minuman", 4000, stock(48)}, {"Coca-Cola", "Minuman", 7000, stock(24)}, {"Pop Ice", "Minuman", 5000, nil},
	} {
		if _, err := tx.Exec(ctx, `INSERT INTO products (tenant_id, name, category, price, stock) VALUES ($1,$2,$3,$4,$5)`,
			tid, p.name, p.category, p.price, p.stock); err != nil {
			return err
		}
	}
	return tx.Commit(ctx)
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
