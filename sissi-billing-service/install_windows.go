//go:build windows

package main

// Pemasangan server lokal di Windows tanpa langkah manual. Dipanggil oleh
// installer (deploy/windows/installer/sissi-billing.iss):
//
//	sissi-billing-server.exe install --data "C:\ProgramData\Sissi Billing" --pgsql "C:\Program Files\Sissi Billing\pgsql" \
//	    [--seed-file berkas-password.txt] [--port 8080]
//
// Yang dilakukan (aman diulang untuk pembaruan):
//  1. PostgreSQL bawaan: initdb ke <data>\pgdata dengan password acak, port
//     5433 hanya di 127.0.0.1 (tidak bentrok dengan PostgreSQL lain), lalu
//     didaftarkan sebagai layanan "SissiBillingDB".
//  2. Database sissi_billing dibuat bila belum ada.
//  3. <data>\.env ditulis (password database, JWT_SECRET acak, password akun
//     awal, WEB_DIR, BACKUP_DIR) dan hanya bisa dibaca Administrator/SYSTEM.
//  4. Firewall: TCP port server & UDP 47900 dari jaringan lokal saja.
//  5. Server didaftarkan sebagai layanan "SissiBilling" (otomatis menyala
//     saat Windows hidup, tanpa perlu login; dinyalakan ulang bila mati).
//
// Perintah lain: uninstall (data tetap), service (dipanggil Windows),
// backup, restart.

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"

	"sissi-billing/localsetup"

	"github.com/jackc/pgx/v5"
	"github.com/joho/godotenv"
	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/svc"
	"golang.org/x/sys/windows/svc/mgr"
)

const (
	serviceName   = "SissiBilling"
	dbServiceName = "SissiBillingDB"
	dbPort        = "5433"
	discoveryPort = "47900"
	fwRuleAPI     = "Sissi Billing API"
	fwRuleDisc    = "Sissi Billing Discovery"
)

func defaultDataDir() string {
	base := os.Getenv("ProgramData")
	if base == "" {
		base = `C:\ProgramData`
	}
	return filepath.Join(base, "Sissi Billing")
}

func exeDir() string {
	exe, err := os.Executable()
	if err != nil {
		return "."
	}
	return filepath.Dir(exe)
}

func runLocalCommand(cmd string, args []string) (int, bool) {
	switch cmd {
	case "install":
		return reportErr(runInstall(args)), true
	case "uninstall":
		return reportErr(runUninstall(args)), true
	case "service":
		return reportErr(runService(args)), true
	case "restart":
		return reportErr(runRestart()), true
	case "backup":
		fs := flag.NewFlagSet("backup", flag.ContinueOnError)
		data := fs.String("data", defaultDataDir(), "folder data")
		_ = fs.Parse(args)
		if err := loadDataEnv(*data); err != nil {
			return reportErr(err), true
		}
		return runBackupNow(), true
	}
	return 0, false
}

func reportErr(err error) int {
	if err != nil {
		fmt.Fprintln(os.Stderr, "❌ "+err.Error())
		return 1
	}
	return 0
}

func step(format string, a ...any) { fmt.Printf("• "+format+"\n", a...) }

// loadDataEnv memuat <data>\.env, menimpa variabel yang sudah ada.
func loadDataEnv(data string) error {
	if err := godotenv.Overload(filepath.Join(data, ".env")); err != nil {
		return fmt.Errorf("tidak bisa membaca %s: %w", filepath.Join(data, ".env"), err)
	}
	return nil
}

// ── install ────────────────────────────────────────────────────────────────

func runInstall(args []string) error {
	fs := flag.NewFlagSet("install", flag.ContinueOnError)
	data := fs.String("data", defaultDataDir(), "folder data (database, .env, backup, log)")
	pgsql := fs.String("pgsql", filepath.Join(exeDir(), "pgsql"), "folder PostgreSQL bawaan")
	port := fs.String("port", "", "port server (bawaan 8080)")
	seedFile := fs.String("seed-file", "", "berkas 2 baris: password admin (pemilik) lalu kasir; dihapus setelah dibaca")
	if err := fs.Parse(args); err != nil {
		return err
	}
	ownerPass, kasirPass, err := localsetup.ReadSeedFile(*seedFile)
	if err != nil {
		return err
	}
	if !windows.GetCurrentProcessToken().IsElevated() {
		return errors.New("jalankan sebagai Administrator")
	}
	pgBin := filepath.Join(*pgsql, "bin")
	if _, err := os.Stat(filepath.Join(pgBin, "postgres.exe")); err != nil {
		return fmt.Errorf("PostgreSQL bawaan tidak ditemukan di %s", pgBin)
	}
	for _, d := range []string{*data, filepath.Join(*data, "logs"), filepath.Join(*data, "backups")} {
		if err := os.MkdirAll(d, 0o755); err != nil {
			return err
		}
	}
	envPath := filepath.Join(*data, ".env")
	old, err := localsetup.ReadEnv(envPath)
	if err != nil {
		return fmt.Errorf("membaca %s: %w", envPath, err)
	}

	// Pembaruan: hentikan layanan server dulu (bila dimatikan paksa, Windows
	// akan menyalakannya lagi), lalu server versi zip lama (Task Scheduler)
	// yang memakai port yang sama.
	_ = stopService(serviceName, 30*time.Second)
	removeLegacyTasks()

	pgdata := filepath.Join(*data, "pgdata")
	dbPass := old["DB_PASS"]
	if _, err := os.Stat(filepath.Join(pgdata, "PG_VERSION")); err != nil {
		if dbPass == "" {
			dbPass = localsetup.RandomHex(24)
		}
		step("Menyiapkan database baru di %s", pgdata)
		if err := initDatabase(pgBin, pgdata, dbPass); err != nil {
			return err
		}
	} else if dbPass == "" {
		return fmt.Errorf("database lama ada di %s tetapi password-nya (%s) hilang", pgdata, envPath)
	} else {
		step("Memakai database yang sudah ada")
	}
	// Layanan database berjalan sebagai NETWORK SERVICE.
	if err := run("icacls", pgdata, "/grant", "*S-1-5-20:(OI)(CI)F", "/T", "/Q"); err != nil {
		return fmt.Errorf("izin folder database: %w", err)
	}

	step("Mendaftarkan layanan database %s", dbServiceName)
	if err := registerDatabaseService(pgBin, pgdata); err != nil {
		return err
	}
	if err := startService(dbServiceName); err != nil {
		return err
	}
	if err := ensureDatabase(dbPass, 90*time.Second); err != nil {
		return err
	}

	step("Menulis konfigurasi %s", envPath)
	env := localsetup.Merge(old, localsetup.EnvPlan{
		Set: map[string]string{
			"GIN_MODE": "release", "DB_HOST": "127.0.0.1", "DB_PORT": dbPort, "DB_USER": "postgres", "DB_NAME": "sissi_billing",
			"DB_PASS": dbPass, "WEB_DIR": filepath.Join(exeDir(), "web"), "BACKUP_DIR": filepath.Join(*data, "backups"), "PG_BIN": pgBin,
		},
		Default: map[string]string{
			"PORT": "8080", "JWT_SECRET": localsetup.RandomHex(32), "DB_TIMEZONE": "Asia/Jakarta",
			"SEED_OWNER_PASSWORD": ownerPass, "SEED_KASIR_PASSWORD": kasirPass,
		},
	})
	if *port != "" {
		env["PORT"] = *port
	}
	if err := writeEnvProtected(envPath, env); err != nil {
		return err
	}
	if err := writeInfo(*data, env["PORT"]); err != nil {
		return err
	}

	step("Membuka firewall untuk jaringan lokal (TCP %s, UDP %s)", env["PORT"], discoveryPort)
	openFirewall(env["PORT"])

	step("Mendaftarkan layanan server %s", serviceName)
	if err := registerServerService(*data); err != nil {
		return err
	}
	if err := startService(serviceName); err != nil {
		return err
	}
	if err := waitHealth(env["PORT"], 90*time.Second); err != nil {
		return fmt.Errorf("%w — lihat %s", err, filepath.Join(*data, "logs", "server.log"))
	}
	// Akun awal sudah dibuat saat server pertama menyala: password-nya tidak
	// perlu disimpan lagi di .env.
	if env["SEED_OWNER_PASSWORD"] != "" || env["SEED_KASIR_PASSWORD"] != "" {
		delete(env, "SEED_OWNER_PASSWORD")
		delete(env, "SEED_KASIR_PASSWORD")
		if err := writeEnvProtected(envPath, env); err != nil {
			return err
		}
	}
	step("Selesai. Kasir: http://localhost:%s", env["PORT"])
	return nil
}

// writeEnvProtected menulis .env lalu membatasinya ke Administrator & SYSTEM
// (berisi password database). WriteEnv membuat berkas baru setiap kali, yang
// mewarisi izin folder — jadi izin dipasang ulang setiap menulis.
func writeEnvProtected(path string, env map[string]string) error {
	if err := localsetup.WriteEnv(path, env); err != nil {
		return err
	}
	if err := run("icacls", path, "/inheritance:r", "/grant:r", "*S-1-5-32-544:F", "*S-1-5-18:F", "/Q"); err != nil {
		return fmt.Errorf("izin .env: %w", err)
	}
	return nil
}

func initDatabase(pgBin, pgdata, password string) error {
	pw, err := os.CreateTemp("", "sissi-pw-*")
	if err != nil {
		return err
	}
	defer os.Remove(pw.Name())
	_, _ = pw.WriteString(password + "\n")
	_ = pw.Close()
	if err := run(filepath.Join(pgBin, "initdb.exe"), "-D", pgdata, "-U", "postgres", "-A", "scram-sha-256",
		"--pwfile", pw.Name(), "-E", "UTF8", "--locale=C"); err != nil {
		_ = os.RemoveAll(pgdata)
		return fmt.Errorf("initdb gagal: %w", err)
	}
	conf := "\r\n# Sissi Billing: hanya dari komputer ini, port terpisah dari PostgreSQL lain.\r\n" +
		"listen_addresses = '127.0.0.1'\r\nport = " + dbPort + "\r\nmax_connections = 50\r\n"
	f, err := os.OpenFile(filepath.Join(pgdata, "postgresql.conf"), os.O_APPEND|os.O_WRONLY, 0)
	if err != nil {
		return err
	}
	defer f.Close()
	_, err = f.WriteString(conf)
	return err
}

func registerDatabaseService(pgBin, pgdata string) error {
	_ = stopService(dbServiceName, 60*time.Second)
	pgCtl := filepath.Join(pgBin, "pg_ctl.exe")
	if exists(dbServiceName) {
		if err := run(pgCtl, "unregister", "-N", dbServiceName); err != nil {
			return fmt.Errorf("melepas layanan database lama: %w", err)
		}
	}
	if err := run(pgCtl, "register", "-N", dbServiceName, "-D", pgdata, "-S", "auto", "-w"); err != nil {
		return fmt.Errorf("mendaftarkan layanan database: %w", err)
	}
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	if s, err := m.OpenService(dbServiceName); err == nil {
		defer s.Close()
		if cfg, err := s.Config(); err == nil {
			cfg.DisplayName = "Sissi Billing Database"
			cfg.Description = "Database PostgreSQL untuk Sissi Billing."
			_ = s.UpdateConfig(cfg)
		}
		_ = s.SetRecoveryActions(restartActions(), 86400)
	}
	return nil
}

// ensureDatabase menunggu PostgreSQL siap lalu membuat database sissi_billing.
func ensureDatabase(password string, timeout time.Duration) error {
	dsn := "host=127.0.0.1 port=" + dbPort + " user=postgres dbname=postgres sslmode=disable password=" + password
	deadline := time.Now().Add(timeout)
	var conn *pgx.Conn
	var err error
	for {
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		conn, err = pgx.Connect(ctx, dsn)
		cancel()
		if err == nil {
			break
		}
		if time.Now().After(deadline) {
			return fmt.Errorf("database tidak bisa dihubungi: %w", err)
		}
		time.Sleep(time.Second)
	}
	ctx := context.Background()
	defer conn.Close(ctx)
	var found bool
	if err := conn.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_database WHERE datname='sissi_billing')`).Scan(&found); err != nil {
		return err
	}
	if !found {
		step("Membuat database sissi_billing")
		if _, err := conn.Exec(ctx, `CREATE DATABASE sissi_billing ENCODING 'UTF8' TEMPLATE template0`); err != nil {
			return err
		}
	}
	return nil
}

func registerServerService(data string) error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	cfg := mgr.Config{
		DisplayName:  "Sissi Billing Server",
		Description:  "Server billing rental PlayStation & PC warnet (kasir di http://localhost).",
		StartType:    mgr.StartAutomatic,
		Dependencies: []string{dbServiceName},
	}
	s, err := m.OpenService(serviceName)
	if err == nil {
		// Pembaruan: perbarui path & argumen (folder pasang bisa berpindah).
		cur, err := s.Config()
		if err != nil {
			s.Close()
			return err
		}
		cur.BinaryPathName = syscall.EscapeArg(exe) + " service --data " + syscall.EscapeArg(data)
		cur.DisplayName, cur.Description, cur.StartType, cur.Dependencies = cfg.DisplayName, cfg.Description, cfg.StartType, cfg.Dependencies
		err = s.UpdateConfig(cur)
		if err != nil {
			s.Close()
			return err
		}
	} else {
		s, err = m.CreateService(serviceName, exe, cfg, "service", "--data", data)
		if err != nil {
			return fmt.Errorf("mendaftarkan layanan server: %w", err)
		}
	}
	defer s.Close()
	return s.SetRecoveryActions(restartActions(), 86400)
}

func restartActions() []mgr.RecoveryAction {
	return []mgr.RecoveryAction{
		{Type: mgr.ServiceRestart, Delay: 5 * time.Second},
		{Type: mgr.ServiceRestart, Delay: 15 * time.Second},
		{Type: mgr.ServiceRestart, Delay: 60 * time.Second},
	}
}

func openFirewall(port string) {
	for _, name := range []string{fwRuleAPI, fwRuleDisc} {
		_ = run("netsh", "advfirewall", "firewall", "delete", "rule", "name="+name)
	}
	// Semua profil (jaringan Wi-Fi rental sering terdeteksi "Public"), tetapi
	// hanya dari subnet lokal — TV, PC warnet, dan HP kasir di Wi-Fi yang sama.
	_ = run("netsh", "advfirewall", "firewall", "add", "rule", "name="+fwRuleAPI, "dir=in", "action=allow",
		"protocol=TCP", "localport="+port, "remoteip=localsubnet", "profile=any")
	_ = run("netsh", "advfirewall", "firewall", "add", "rule", "name="+fwRuleDisc, "dir=in", "action=allow",
		"protocol=UDP", "localport="+discoveryPort, "remoteip=localsubnet", "profile=any")
}

func removeLegacyTasks() {
	_ = run("schtasks", "/delete", "/tn", "Sissi Billing Server", "/f")
	_ = run("schtasks", "/delete", "/tn", "Sissi Billing Backup", "/f")
	_ = run("taskkill", "/im", "sissi-billing-server.exe", "/fi", fmt.Sprintf("PID ne %d", os.Getpid()), "/f")
}

// writeInfo: <data>\info.json untuk ikon tray (tidak berisi rahasia).
func writeInfo(data, port string) error {
	b, _ := json.MarshalIndent(map[string]string{"port": port, "version": AppVersion, "data": data}, "", "  ")
	return os.WriteFile(filepath.Join(data, "info.json"), b, 0o644)
}

func waitHealth(port string, timeout time.Duration) error {
	deadline := time.Now().Add(timeout)
	client := &http.Client{Timeout: 3 * time.Second}
	for time.Now().Before(deadline) {
		if res, err := client.Get("http://127.0.0.1:" + port + "/health"); err == nil {
			_, _ = io.Copy(io.Discard, res.Body)
			res.Body.Close()
			if res.StatusCode == http.StatusOK {
				return nil
			}
		}
		time.Sleep(time.Second)
	}
	return errors.New("server belum menjawab di port " + port)
}

// ── uninstall & restart ────────────────────────────────────────────────────

func runUninstall(args []string) error {
	fs := flag.NewFlagSet("uninstall", flag.ContinueOnError)
	data := fs.String("data", defaultDataDir(), "folder data")
	pgsql := fs.String("pgsql", filepath.Join(exeDir(), "pgsql"), "folder PostgreSQL bawaan")
	if err := fs.Parse(args); err != nil {
		return err
	}
	step("Menghentikan & menghapus layanan")
	_ = stopService(serviceName, 30*time.Second)
	_ = deleteService(serviceName)
	_ = stopService(dbServiceName, 60*time.Second)
	if exists(dbServiceName) {
		if err := run(filepath.Join(*pgsql, "bin", "pg_ctl.exe"), "unregister", "-N", dbServiceName); err != nil {
			_ = deleteService(dbServiceName)
		}
	}
	for _, name := range []string{fwRuleAPI, fwRuleDisc} {
		_ = run("netsh", "advfirewall", "firewall", "delete", "rule", "name="+name)
	}
	step("Data (database, backup, .env) tetap disimpan di %s", *data)
	return nil
}

func runRestart() error {
	_ = stopService(serviceName, 30*time.Second)
	if err := startService(dbServiceName); err != nil {
		return err
	}
	return startService(serviceName)
}

// ── layanan Windows ────────────────────────────────────────────────────────

func runService(args []string) error {
	fs := flag.NewFlagSet("service", flag.ContinueOnError)
	data := fs.String("data", defaultDataDir(), "folder data")
	if err := fs.Parse(args); err != nil {
		return err
	}
	// Layanan mulai di System32: semua path relatif dihitung dari folder exe.
	_ = os.Chdir(exeDir())
	logFile := openLog(filepath.Join(*data, "logs", "server.log"))
	if logFile != nil {
		log.SetOutput(logFile)
		os.Stdout, os.Stderr = logFile, logFile
		defer logFile.Close()
	}
	if err := loadDataEnv(*data); err != nil {
		log.Printf("❌ %v", err)
		return err
	}
	inService, err := svc.IsWindowsService()
	if err != nil || !inService {
		// Dijalankan manual dari konsol: tetap jalan sampai Ctrl+C.
		ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt)
		defer stop()
		runServer(ctx)
		return nil
	}
	return svc.Run(serviceName, &sissiService{})
}

type sissiService struct{}

func (sissiService) Execute(_ []string, req <-chan svc.ChangeRequest, status chan<- svc.Status) (bool, uint32) {
	status <- svc.Status{State: svc.StartPending}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() {
		runServer(ctx)
		close(done)
	}()
	status <- svc.Status{State: svc.Running, Accepts: svc.AcceptStop | svc.AcceptShutdown}
	for {
		select {
		case c := <-req:
			switch c.Cmd {
			case svc.Interrogate:
				status <- c.CurrentStatus
			case svc.Stop, svc.Shutdown:
				status <- svc.Status{State: svc.StopPending}
				cancel()
				select {
				case <-done:
				case <-time.After(20 * time.Second):
				}
				return false, 0
			}
		case <-done:
			// Server berhenti sendiri (mis. database belum siap): kode
			// keluar bukan nol supaya Windows menyalakannya ulang.
			cancel()
			return true, 1
		}
	}
}

// openLog membuka log server; log di atas 10 MB diputar ke server.log.1.
func openLog(path string) *os.File {
	_ = os.MkdirAll(filepath.Dir(path), 0o755)
	if st, err := os.Stat(path); err == nil && st.Size() > 10<<20 {
		_ = os.Rename(path, path+".1")
	}
	f, err := os.OpenFile(path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o644)
	if err != nil {
		return nil
	}
	return f
}

// ── bantuan layanan ────────────────────────────────────────────────────────

func exists(name string) bool {
	m, err := mgr.Connect()
	if err != nil {
		return false
	}
	defer m.Disconnect()
	s, err := m.OpenService(name)
	if err != nil {
		return false
	}
	s.Close()
	return true
}

func startService(name string) error {
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	s, err := m.OpenService(name)
	if err != nil {
		return fmt.Errorf("layanan %s tidak ada: %w", name, err)
	}
	defer s.Close()
	if st, err := s.Query(); err == nil && (st.State == svc.Running || st.State == svc.StartPending) {
		return nil
	}
	if err := s.Start(); err != nil {
		return fmt.Errorf("menyalakan %s: %w", name, err)
	}
	return waitState(s, svc.Running, 90*time.Second)
}

func stopService(name string, timeout time.Duration) error {
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	s, err := m.OpenService(name)
	if err != nil {
		return err
	}
	defer s.Close()
	st, err := s.Query()
	if err != nil || st.State == svc.Stopped {
		return err
	}
	if _, err := s.Control(svc.Stop); err != nil {
		return err
	}
	return waitState(s, svc.Stopped, timeout)
}

func deleteService(name string) error {
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	s, err := m.OpenService(name)
	if err != nil {
		return err
	}
	defer s.Close()
	return s.Delete()
}

func waitState(s *mgr.Service, want svc.State, timeout time.Duration) error {
	deadline := time.Now().Add(timeout)
	for {
		st, err := s.Query()
		if err != nil {
			return err
		}
		if st.State == want {
			return nil
		}
		if want == svc.Running && st.State == svc.Stopped {
			return fmt.Errorf("layanan %s berhenti lagi — lihat log", s.Name)
		}
		if time.Now().After(deadline) {
			return fmt.Errorf("layanan %s belum %v", s.Name, want)
		}
		time.Sleep(500 * time.Millisecond)
	}
}

// run menjalankan program tanpa jendela; keluarannya ikut di pesan galat.
func run(name string, args ...string) error {
	cmd := exec.Command(name, args...)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	out, err := cmd.CombinedOutput()
	if err != nil {
		msg := strings.TrimSpace(string(out))
		if len(msg) > 600 {
			msg = msg[len(msg)-600:]
		}
		return fmt.Errorf("%s: %v %s", filepath.Base(name), err, msg)
	}
	return nil
}
