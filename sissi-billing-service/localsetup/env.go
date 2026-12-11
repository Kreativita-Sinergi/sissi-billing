// Package localsetup berisi bagian pemasangan server lokal yang tidak
// bergantung pada Windows: berkas .env, rahasia acak, dan backup database.
// Bagian khusus Windows (layanan, firewall, PostgreSQL bawaan) ada di
// package main (install_windows.go).
package localsetup

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/joho/godotenv"
)

// RandomHex: rahasia acak sepanjang n byte (2n karakter hex).
func RandomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

// ReadEnv membaca .env; berkas yang belum ada = peta kosong.
func ReadEnv(path string) (map[string]string, error) {
	m, err := godotenv.Read(path)
	if errors.Is(err, os.ErrNotExist) {
		return map[string]string{}, nil
	}
	return m, err
}

// EnvPlan: nilai yang SELALU ditulis (Set), dan yang hanya diisi bila belum
// ada (Default) — mis. JWT_SECRET dan password akun awal tidak boleh berganti
// saat installer dijalankan ulang untuk pembaruan.
type EnvPlan struct {
	Set     map[string]string
	Default map[string]string
}

// Merge menggabungkan .env lama dengan rencana; kunci lain dibiarkan.
func Merge(old map[string]string, p EnvPlan) map[string]string {
	out := make(map[string]string, len(old)+len(p.Set)+len(p.Default))
	for k, v := range old {
		out[k] = v
	}
	for k, v := range p.Default {
		if strings.TrimSpace(out[k]) == "" && v != "" {
			out[k] = v
		}
	}
	for k, v := range p.Set {
		out[k] = v
	}
	return out
}

// WriteEnv menulis .env secara atomik (berkas sementara lalu rename), urut
// kunci, dengan nilai dikutip supaya karakter apa pun terbaca godotenv.
func WriteEnv(path string, m map[string]string) error {
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	var b strings.Builder
	b.WriteString("# Dibuat oleh installer Sissi Billing. Simpan baik-baik: berisi password database.\r\n")
	for _, k := range keys {
		b.WriteString(k + "=" + quote(m[k]) + "\r\n")
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, []byte(b.String()), 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

// quote: kutip tunggal bila tidak ada kutip tunggal di dalamnya (godotenv
// membacanya apa adanya, tanpa $ ekspansi); selain itu kutip ganda + escape.
func quote(v string) string {
	if !strings.Contains(v, "'") && !strings.ContainsAny(v, "\r\n") {
		return "'" + v + "'"
	}
	r := strings.NewReplacer(`\`, `\\`, `"`, `\"`, "\n", `\n`, "\r", `\r`, "$", `\$`)
	return `"` + r.Replace(v) + `"`
}

// ReadSeedFile membaca password akun awal dari berkas sementara buatan
// installer (baris 1 pemilik, baris 2 kasir) lalu menghapusnya, supaya
// password tidak muncul di baris perintah. path "" = tidak ada.
func ReadSeedFile(path string) (owner, kasir string, err error) {
	if path == "" {
		return "", "", nil
	}
	b, err := os.ReadFile(path)
	_ = os.Remove(path)
	if err != nil {
		return "", "", err
	}
	text := strings.TrimPrefix(string(b), "\ufeff")
	lines := strings.Split(strings.ReplaceAll(text, "\r\n", "\n"), "\n")
	if len(lines) > 0 {
		owner = lines[0]
	}
	if len(lines) > 1 {
		kasir = lines[1]
	}
	return owner, kasir, nil
}
