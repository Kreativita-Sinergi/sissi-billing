package helper

import (
	"os"
	"strings"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

// IsPlatformAdmin: akun berada di tenant platform tim Sissi
// (entity.PlatformTenantID, bukan rental). SETIAP akun aktif di tenant itu
// adalah Admin Sissi (status aktif dicek pemanggil); akun di tenant platform
// hanya bisa dibuat lewat `sissi-billing create-platform-admin` atau halaman
// Tim admin (/admin/tim). Admin Sissi boleh membuka /api/v1/admin/*.
//
// PLATFORM_ADMINS (lama) tidak lagi diperlukan. Bila masih diisi, username
// yang tercantum tetap diterima tetapi HANYA di tenant platform — env itu
// tidak pernah memperluas akses: akun rental mana pun (termasuk "admin"
// rental bawaan) tidak menjadi admin walau tercantum.
func IsPlatformAdmin(username string, tenantID uuid.UUID) bool {
	return strings.TrimSpace(username) != "" && tenantID == entity.PlatformTenantID
}

// PlatformAdminsListed: username tercantum di env PLATFORM_ADMINS lama
// (pisah koma, tanpa membedakan huruf besar/kecil). Hanya informasi —
// tidak memengaruhi akses (lihat IsPlatformAdmin).
func PlatformAdminsListed(username string) bool {
	username = strings.TrimSpace(username)
	for _, admin := range strings.Split(os.Getenv("PLATFORM_ADMINS"), ",") {
		if admin = strings.TrimSpace(admin); admin != "" && strings.EqualFold(admin, username) {
			return true
		}
	}
	return false
}

// AddMonths menambah n bulan kalender pada t (di zona bisnis Location).
// Tanggal yang tidak ada di bulan tujuan dipotong ke akhir bulan:
// 31 Jan + 1 bulan = 28/29 Feb (bukan 2/3 Mar seperti time.AddDate).
func AddMonths(t time.Time, n int) time.Time {
	local := t.In(Location)
	y, m, d := local.Date()
	first := time.Date(y, m+time.Month(n), 1, local.Hour(), local.Minute(), local.Second(), local.Nanosecond(), Location)
	last := time.Date(first.Year(), first.Month()+1, 0, 0, 0, 0, 0, Location).Day()
	if d > last {
		d = last
	}
	return time.Date(first.Year(), first.Month(), d, local.Hour(), local.Minute(), local.Second(), local.Nanosecond(), Location)
}
