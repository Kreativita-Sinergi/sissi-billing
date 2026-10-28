package helper

import (
	"os"
	"strings"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

// IsPlatformAdmin: akun berada di tenant platform tim Sissi
// (entity.PlatformTenantID, bukan rental) DAN username-nya termasuk
// PLATFORM_ADMINS, daftar akun tim Sissi yang dipisah koma, tanpa membedakan
// huruf besar/kecil. Syarat tenant mencegah pemilik rental mana pun —
// termasuk akun "admin" rental bawaan — menjadi admin hanya karena
// username-nya tercantum. Akun di tenant platform dibuat dengan
// `sissi-billing create-platform-admin`. Admin Sissi boleh membuka
// /api/v1/admin/* (melihat dan mengatur semua rental). Kosong = tidak ada
// admin.
//
// Dibaca dari env setiap kali (murah) supaya tes dan perubahan konfigurasi
// tidak perlu inisialisasi khusus.
func IsPlatformAdmin(username string, tenantID uuid.UUID) bool {
	username = strings.TrimSpace(username)
	if username == "" || tenantID != entity.PlatformTenantID {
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
