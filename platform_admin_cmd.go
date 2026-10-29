package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"time"

	"sissi-billing/config"
	"sissi-billing/helper"
	"sissi-billing/seeder"
)

// credentialsFile: berkas kredensial di folder kerja (mode 0600, ditimpa).
const credentialsFile = "platform-admin-credentials.txt"

// runCreatePlatformAdmin: `sissi-billing create-platform-admin [--username
// sissi-admin] [--name "Admin Sissi"] [--reset-password]`. Membaca .env
// seperti server, menjalankan migrasi yang belum jalan, lalu membuat akun
// Admin Sissi di tenant platform. Password hanya ditulis ke berkas
// kredensial, tidak pernah dicetak. Tidak menyalakan server HTTP/scheduler.
func runCreatePlatformAdmin(args []string) int {
	fs := flag.NewFlagSet("create-platform-admin", flag.ContinueOnError)
	username := fs.String("username", "sissi-admin", "username akun Admin Sissi")
	name := fs.String("name", "Admin Sissi", "nama tampilan akun (hanya untuk akun baru)")
	reset := fs.Bool("reset-password", false, "buat password baru untuk akun Admin Sissi yang sudah ada")
	password := fs.String("password", "", "password awal (kosong = acak); password lemah wajib diganti saat login pertama")
	fs.Usage = func() {
		fmt.Fprintln(fs.Output(), "Pemakaian: sissi-billing create-platform-admin [--username sissi-admin] [--name \"Admin Sissi\"] [--reset-password] [--password ...]")
		fs.PrintDefaults()
	}
	if err := fs.Parse(args); err != nil {
		return 2
	}
	if fs.NArg() > 0 {
		fmt.Fprintf(os.Stderr, "❌ Argumen tidak dikenal: %v\n", fs.Args())
		fs.Usage()
		return 2
	}

	db := config.SetupDatabase() // juga menjalankan migrasi yang belum jalan
	defer db.Close()

	// Siapkan berkas sementara (0600) sebelum akun diubah: bila folder tidak
	// bisa ditulis, akun belum disentuh.
	tmp, err := os.CreateTemp(".", "."+credentialsFile+".*")
	if err != nil {
		fmt.Fprintf(os.Stderr, "❌ Tidak bisa menulis berkas kredensial di folder ini: %v\n", err)
		return 1
	}
	defer func() { _ = os.Remove(tmp.Name()) }()
	defer tmp.Close()
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	res, err := seeder.CreatePlatformAdmin(ctx, db, *username, *name, *reset, *password)
	if err != nil {
		fmt.Fprintf(os.Stderr, "❌ %v\n", err)
		return 1
	}

	if err := writeCredentials(tmp, res); err != nil {
		fmt.Fprintf(os.Stderr, "❌ Akun tersimpan tetapi berkas kredensial gagal ditulis (%v). Jalankan ulang dengan --reset-password.\n", err)
		return 1
	}
	path, _ := filepath.Abs(credentialsFile)
	if res.Created {
		fmt.Printf("✅ Akun Admin Sissi %q dibuat.\n", res.Username)
	} else {
		fmt.Printf("✅ Password akun Admin Sissi %q diganti.\n", res.Username)
	}
	fmt.Printf("🔑 Kredensial (username & password) ditulis ke %s (mode 600).\n", path)
	fmt.Println("   Simpan di password manager, lalu hapus berkas itu.")
	fmt.Println("👉 Login di /masuk. Admin lain bisa ditambahkan dari menu Tim admin (/admin/tim).")
	return 0
}

func writeCredentials(tmp *os.File, res seeder.PlatformAdminResult) error {
	body := fmt.Sprintf("# Sissi Billing — akun Admin Sissi (%s)\n"+
		"# Login di halaman /masuk. Simpan di password manager, lalu hapus berkas ini.\n"+
		"username: %s\npassword: %s\n",
		time.Now().In(helper.Location).Format("2006-01-02 15:04 MST"), res.Username, res.Password)
	if err := tmp.Chmod(0o600); err != nil {
		return err
	}
	if _, err := tmp.WriteString(body); err != nil {
		return err
	}
	if err := tmp.Close(); err != nil {
		return err
	}
	// Rename menimpa berkas lama; mode 0600 ikut berkas sementara.
	return os.Rename(tmp.Name(), credentialsFile)
}
