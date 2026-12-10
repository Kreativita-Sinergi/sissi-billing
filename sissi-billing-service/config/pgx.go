package config

import (
	"context"
	"embed"
	"fmt"
	"log"
	"os"
	"sort"
	"strconv"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

//go:embed migrations/*.sql
var migrationFiles embed.FS

// SetupDatabase membuat pool PostgreSQL satu-satunya untuk seluruh proses lalu
// menjalankan migrasi yang belum pernah dijalankan.
func SetupDatabase() *pgxpool.Pool {
	dbHost := envString("DB_HOST", "127.0.0.1")
	dbPort := envString("DB_PORT", "5432")
	dbName := envString("DB_NAME", "sissi_billing")
	dbUser := envString("DB_USER", "postgres")
	dbPass := os.Getenv("DB_PASS")

	dsn := fmt.Sprintf("host=%s user=%s dbname=%s port=%s sslmode=%s",
		dbHost, dbUser, dbName, dbPort, envString("DB_SSLMODE", "disable"))
	if dbPass != "" {
		dsn += " password=" + dbPass
	}

	poolConfig, err := pgxpool.ParseConfig(dsn)
	if err != nil {
		log.Fatalf("❌ Konfigurasi database tidak valid: %v", err)
	}
	poolConfig.MaxConns = int32(envInt("DB_MAX_CONNS", 15))
	poolConfig.MinConns = int32(envInt("DB_MIN_CONNS", 2))
	poolConfig.MaxConnLifetime = 10 * time.Minute
	poolConfig.MaxConnIdleTime = 5 * time.Minute
	poolConfig.ConnConfig.RuntimeParams["timezone"] = envString("DB_TIMEZONE", "Asia/Jakarta")
	poolConfig.ConnConfig.RuntimeParams["application_name"] = "sissi-billing"

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	pool, err := pgxpool.NewWithConfig(ctx, poolConfig)
	if err != nil {
		log.Fatalf("❌ Gagal membuat pool database: %v", err)
	}
	if err := pool.Ping(ctx); err != nil {
		pool.Close()
		log.Fatalf("❌ Gagal terhubung ke database %s@%s:%s/%s: %v", dbUser, dbHost, dbPort, dbName, err)
	}
	if err := migrate(ctx, pool); err != nil {
		pool.Close()
		log.Fatalf("❌ Migrasi gagal: %v", err)
	}
	return pool
}

// migrate menjalankan berkas di config/migrations berurutan nama, masing-masing
// dalam transaksinya sendiri, dan mencatatnya di schema_migrations.
func migrate(ctx context.Context, pool *pgxpool.Pool) error {
	if _, err := pool.Exec(ctx, `CREATE TABLE IF NOT EXISTS schema_migrations (
		version TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW())`); err != nil {
		return err
	}
	entries, err := migrationFiles.ReadDir("migrations")
	if err != nil {
		return err
	}
	names := make([]string, 0, len(entries))
	for _, e := range entries {
		names = append(names, e.Name())
	}
	sort.Strings(names)

	for _, name := range names {
		var exists bool
		if err := pool.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM schema_migrations WHERE version=$1)`, name).Scan(&exists); err != nil {
			return err
		}
		if exists {
			continue
		}
		body, err := migrationFiles.ReadFile("migrations/" + name)
		if err != nil {
			return err
		}
		tx, err := pool.Begin(ctx)
		if err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, string(body)); err != nil {
			_ = tx.Rollback(ctx)
			return fmt.Errorf("%s: %w", name, err)
		}
		if _, err := tx.Exec(ctx, `INSERT INTO schema_migrations (version) VALUES ($1)`, name); err != nil {
			_ = tx.Rollback(ctx)
			return err
		}
		if err := tx.Commit(ctx); err != nil {
			return err
		}
		log.Printf("📦 Migrasi %s diterapkan", name)
	}
	return nil
}

func envString(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func envInt(key string, fallback int) int {
	if v, err := strconv.Atoi(os.Getenv(key)); err == nil {
		return v
	}
	return fallback
}

// Migrate menjalankan migrasi pada pool yang sudah ada (dipakai tes).
func Migrate(ctx context.Context, pool *pgxpool.Pool) error { return migrate(ctx, pool) }
