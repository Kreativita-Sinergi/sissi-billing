package helper

import (
	"os"
	"strings"

	"github.com/google/uuid"
)

// IsPlatformAdmin: akun berada di rental milik Sissi (PLATFORM_TENANT_ID,
// bawaan = rental bawaan) DAN username-nya (atau email pemilik) termasuk
// PLATFORM_ADMINS, daftar akun tim Sissi yang dipisah koma, tanpa
// membedakan huruf besar/kecil. Syarat rental mencegah rental lain menjadi
// admin hanya dengan membuat pengguna bernama sama (mis. bila akun "admin"
// Sissi suatu saat dihapus). Admin Sissi boleh membuka /api/v1/admin/* (melihat dan
// mengatur semua rental), apa pun tenant akunnya. Kosong = tidak ada admin.
//
// Dibaca dari env setiap kali (murah) supaya tes dan perubahan konfigurasi
// tidak perlu inisialisasi khusus.
func IsPlatformAdmin(username string, tenantID uuid.UUID) bool {
	username = strings.TrimSpace(username)
	if username == "" || tenantID != PlatformTenantID() {
		return false
	}
	for _, admin := range strings.Split(os.Getenv("PLATFORM_ADMINS"), ",") {
		if admin = strings.TrimSpace(admin); admin != "" && strings.EqualFold(admin, username) {
			return true
		}
	}
	return false
}

// PlatformAdminsConfigured: ada minimal satu admin Sissi di PLATFORM_ADMINS.
func PlatformAdminsConfigured() bool {
	return strings.Trim(strings.TrimSpace(os.Getenv("PLATFORM_ADMINS")), ",") != ""
}

// PlatformTenantID: rental tim Sissi. Bawaan = rental bawaan hasil migrasi.
func PlatformTenantID() uuid.UUID {
	if id, err := uuid.Parse(strings.TrimSpace(os.Getenv("PLATFORM_TENANT_ID"))); err == nil {
		return id
	}
	return uuid.MustParse("00000000-0000-0000-0000-000000000001")
}
