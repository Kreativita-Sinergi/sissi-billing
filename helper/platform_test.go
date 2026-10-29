package helper

import (
	"testing"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

func TestIsPlatformAdmin(t *testing.T) {
	// Semua akun (aktif) di tenant platform adalah admin, dengan atau tanpa
	// PLATFORM_ADMINS.
	for _, env := range []string{"", " Sissi-Admin , ops@Sissi.id,,admin"} {
		t.Setenv("PLATFORM_ADMINS", env)
		for _, name := range []string{"sissi-admin", "SISSI-ADMIN", "ops@sissi.id", "admin-baru"} {
			if !IsPlatformAdmin(name, entity.PlatformTenantID) {
				t.Errorf("PLATFORM_ADMINS=%q: %q di tenant platform harus admin", env, name)
			}
		}
		if IsPlatformAdmin("  ", entity.PlatformTenantID) {
			t.Error("username kosong bukan admin")
		}
		// Username tercantum tapi akun milik rental (termasuk rental bawaan):
		// PLATFORM_ADMINS tidak memperluas akses.
		for _, tenant := range []uuid.UUID{entity.DefaultTenantID, uuid.New()} {
			if IsPlatformAdmin("admin", tenant) || IsPlatformAdmin("sissi-admin", tenant) {
				t.Errorf("akun di rental %s tidak boleh jadi Admin Sissi", tenant)
			}
		}
	}
	// PLATFORM_TENANT_ID lama tidak lagi dibaca.
	t.Setenv("PLATFORM_TENANT_ID", entity.DefaultTenantID.String())
	if IsPlatformAdmin("admin", entity.DefaultTenantID) {
		t.Error("PLATFORM_TENANT_ID tidak boleh menjadikan rental sebagai tenant platform")
	}
	t.Setenv("PLATFORM_ADMINS", " Sissi-Admin ,ops")
	if !PlatformAdminsListed("sissi-admin") || PlatformAdminsListed("kasir") {
		t.Error("PlatformAdminsListed salah membaca env")
	}
}

func TestAddMonths(t *testing.T) {
	at := func(y int, m time.Month, d int) time.Time { return time.Date(y, m, d, 10, 30, 0, 0, Location) }
	for _, c := range []struct {
		from time.Time
		n    int
		want time.Time
	}{
		{at(2026, 1, 15), 1, at(2026, 2, 15)},
		{at(2026, 1, 31), 1, at(2026, 2, 28)},
		{at(2028, 1, 31), 1, at(2028, 2, 29)},
		{at(2026, 3, 31), 1, at(2026, 4, 30)},
		{at(2026, 11, 30), 3, at(2027, 2, 28)},
		{at(2026, 10, 29), 12, at(2027, 10, 29)},
		{at(2026, 8, 31), 36, at(2029, 8, 31)},
	} {
		if got := AddMonths(c.from, c.n); !got.Equal(c.want) {
			t.Errorf("AddMonths(%s, %d) = %s, ingin %s", c.from, c.n, got, c.want)
		}
	}
}
