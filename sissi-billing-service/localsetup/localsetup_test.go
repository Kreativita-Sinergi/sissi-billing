package localsetup

import (
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	"github.com/joho/godotenv"
)

func TestEnvMergeKeepsSecretsAndRoundTrips(t *testing.T) {
	path := filepath.Join(t.TempDir(), ".env")
	old := map[string]string{"JWT_SECRET": "lama", "PORT": "9090", "CUSTOM": "x"}
	m := Merge(old, EnvPlan{
		Set:     map[string]string{"DB_PORT": "5433", "WEB_DIR": `C:\Program Files\Sissi Billing\web`},
		Default: map[string]string{"JWT_SECRET": "baru", "PORT": "8080", "SEED_OWNER_PASSWORD": `Pa$$ "w'0rd" #1`},
	})
	if m["JWT_SECRET"] != "lama" || m["PORT"] != "9090" || m["CUSTOM"] != "x" || m["DB_PORT"] != "5433" {
		t.Fatalf("merge salah: %v", m)
	}
	if err := WriteEnv(path, m); err != nil {
		t.Fatal(err)
	}
	back, err := godotenv.Read(path)
	if err != nil {
		t.Fatal(err)
	}
	for k, v := range m {
		if back[k] != v {
			t.Fatalf("%s: tertulis %q, terbaca %q", k, v, back[k])
		}
	}
	if missing, _ := ReadEnv(filepath.Join(t.TempDir(), "tidak-ada")); len(missing) != 0 {
		t.Fatal("berkas yang belum ada = kosong")
	}
}

func TestNextRunAndRotate(t *testing.T) {
	loc := time.FixedZone("WIB", 7*3600)
	now := time.Date(2026, 12, 11, 22, 0, 0, 0, loc)
	if got := NextRun(now, "23:30"); !got.Equal(time.Date(2026, 12, 11, 23, 30, 0, 0, loc)) {
		t.Fatalf("hari ini: %v", got)
	}
	if got := NextRun(now, "08:00"); !got.Equal(time.Date(2026, 12, 12, 8, 0, 0, 0, loc)) {
		t.Fatalf("besok: %v", got)
	}

	dir := t.TempDir()
	for i, age := range []int{60, 50, 40, 35, 2} {
		f := filepath.Join(dir, "sissi_billing_2026120"+string(rune('1'+i))+"_0000.backup")
		_ = os.WriteFile(f, []byte("x"), 0o644)
		ts := now.AddDate(0, 0, -age)
		_ = os.Chtimes(f, ts, ts)
	}
	Rotate(dir, 30, now)
	left, _ := filepath.Glob(filepath.Join(dir, "*.backup"))
	// 5 berkas: 2 tertua (60 & 50 hari) dihapus, 3 terbaru selalu disisakan
	// walau ada yang lebih tua dari 30 hari.
	if len(left) != 3 {
		t.Fatalf("sisa %d backup: %v", len(left), left)
	}
}

// Backup sungguhan ke PostgreSQL lokal (dilewati bila pg_dump/server tidak ada).
func TestBackupWithPgDump(t *testing.T) {
	if _, err := exec.LookPath("pg_dump"); err != nil {
		t.Skip("pg_dump tidak ada")
	}
	if err := exec.Command("pg_isready", "-h", "127.0.0.1").Run(); err != nil {
		t.Skip("PostgreSQL tidak berjalan")
	}
	user := os.Getenv("USER")
	c := BackupConfig{Dir: t.TempDir(), Host: "127.0.0.1", Port: "5432", User: user, Database: "postgres"}
	file, err := Backup(context.Background(), c, time.Now())
	if err != nil {
		t.Fatal(err)
	}
	if st, err := os.Stat(file); err != nil || st.Size() == 0 {
		t.Fatalf("berkas backup kosong: %v", err)
	}
	c.Database = "database_yang_tidak_ada"
	if _, err := Backup(context.Background(), c, time.Now().Add(time.Minute)); err == nil {
		t.Fatal("database salah harus gagal")
	}
	if parts, _ := filepath.Glob(filepath.Join(c.Dir, "*.part")); len(parts) != 0 {
		t.Fatal("berkas setengah jadi harus dihapus")
	}
}

func TestReadSeedFile(t *testing.T) {
	path := filepath.Join(t.TempDir(), "seed.txt")
	_ = os.WriteFile(path, []byte("\ufeffPemilik $1 #a\r\nKasir%PATH%!x\r\n"), 0o600)
	owner, kasir, err := ReadSeedFile(path)
	if err != nil || owner != "Pemilik $1 #a" || kasir != "Kasir%PATH%!x" {
		t.Fatalf("%q %q %v", owner, kasir, err)
	}
	if _, err := os.Stat(path); !os.IsNotExist(err) {
		t.Fatal("berkas password harus dihapus")
	}
	if o, k, err := ReadSeedFile(""); o != "" || k != "" || err != nil {
		t.Fatal("tanpa berkas")
	}
}
