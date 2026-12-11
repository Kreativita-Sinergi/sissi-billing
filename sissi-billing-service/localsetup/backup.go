package localsetup

import (
	"context"
	"fmt"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"sort"
	"strings"
	"time"
)

// BackupConfig: koneksi database dan tempat menyimpan backup.
type BackupConfig struct {
	PgBin    string // folder berisi pg_dump ("" = cari di PATH)
	Dir      string // folder backup
	KeepDays int    // backup yang lebih tua dihapus (0 = 30 hari)
	Host     string
	Port     string
	User     string
	Password string
	Database string
}

// BackupFromEnv membaca konfigurasi dari variabel lingkungan server
// (DB_*, BACKUP_DIR, BACKUP_KEEP_DAYS, PG_BIN).
func BackupFromEnv() BackupConfig {
	env := func(k, d string) string {
		if v := os.Getenv(k); v != "" {
			return v
		}
		return d
	}
	keep := 30
	_, _ = fmt.Sscanf(os.Getenv("BACKUP_KEEP_DAYS"), "%d", &keep)
	return BackupConfig{
		PgBin: os.Getenv("PG_BIN"), Dir: os.Getenv("BACKUP_DIR"), KeepDays: keep,
		Host: env("DB_HOST", "127.0.0.1"), Port: env("DB_PORT", "5432"), User: env("DB_USER", "postgres"),
		Password: os.Getenv("DB_PASS"), Database: env("DB_NAME", "sissi_billing"),
	}
}

func (c BackupConfig) pgDump() string {
	name := "pg_dump"
	if runtime.GOOS == "windows" {
		name += ".exe"
	}
	if c.PgBin == "" {
		return name
	}
	return filepath.Join(c.PgBin, name)
}

// Backup membuat satu berkas pg_dump (format custom) lalu membuang backup
// lama. Mengembalikan path berkas baru.
func Backup(ctx context.Context, c BackupConfig, now time.Time) (string, error) {
	if c.Dir == "" {
		return "", fmt.Errorf("BACKUP_DIR belum diatur")
	}
	if err := os.MkdirAll(c.Dir, 0o755); err != nil {
		return "", err
	}
	file := filepath.Join(c.Dir, "sissi_billing_"+now.Format("20060102_1504")+".backup")
	tmp := file + ".part"
	cmd := exec.CommandContext(ctx, c.pgDump(), "-h", c.Host, "-p", c.Port, "-U", c.User, "-F", "c", "-f", tmp, c.Database)
	cmd.Env = append(os.Environ(), "PGPASSWORD="+c.Password)
	hideWindow(cmd)
	if out, err := cmd.CombinedOutput(); err != nil {
		_ = os.Remove(tmp)
		return "", fmt.Errorf("pg_dump gagal: %v: %s", err, strings.TrimSpace(string(out)))
	}
	if err := os.Rename(tmp, file); err != nil {
		return "", err
	}
	Rotate(c.Dir, c.KeepDays, now)
	return file, nil
}

// Rotate menghapus backup sissi_billing_*.backup yang lebih tua dari keepDays
// hari, tetapi selalu menyisakan 3 backup terbaru.
func Rotate(dir string, keepDays int, now time.Time) {
	if keepDays <= 0 {
		keepDays = 30
	}
	files, _ := filepath.Glob(filepath.Join(dir, "sissi_billing_*.backup"))
	sort.Strings(files) // nama berisi waktu: urut = urut waktu
	if len(files) <= 3 {
		return
	}
	cutoff := now.AddDate(0, 0, -keepDays)
	for _, f := range files[:len(files)-3] {
		if st, err := os.Stat(f); err == nil && st.ModTime().Before(cutoff) {
			_ = os.Remove(f)
		}
	}
}

// NextRun: waktu jadwal berikutnya untuk jam "HH:MM" setelah now.
func NextRun(now time.Time, at string) time.Time {
	var h, m int
	if _, err := fmt.Sscanf(at, "%d:%d", &h, &m); err != nil || h < 0 || h > 23 || m < 0 || m > 59 {
		h, m = 23, 30
	}
	next := time.Date(now.Year(), now.Month(), now.Day(), h, m, 0, 0, now.Location())
	if !next.After(now) {
		next = next.AddDate(0, 0, 1)
	}
	return next
}

// RunDailyBackups: backup setiap hari pada jam [at] sampai ctx selesai.
// Dipakai server lokal bila BACKUP_DIR diisi (installer Windows).
func RunDailyBackups(ctx context.Context, c BackupConfig, at string) {
	for {
		wait := time.Until(NextRun(time.Now(), at))
		select {
		case <-ctx.Done():
			return
		case <-time.After(wait):
		}
		if file, err := Backup(ctx, c, time.Now()); err != nil {
			log.Printf("⚠️ Backup harian gagal: %v", err)
		} else {
			log.Printf("💾 Backup harian: %s", file)
		}
	}
}
