package helper

import (
	"testing"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

func TestIsPlatformAdmin(t *testing.T) {
	t.Setenv("PLATFORM_ADMINS", " Sissi-Admin , ops@Sissi.id,,admin")
	for name, want := range map[string]bool{
		"sissi-admin": true, "SISSI-ADMIN": true, " sissi-admin ": true, "ops@sissi.id": true, "admin": true,
		"kasir": false, "": false, "sissi": false, "sissi-admin,ops@sissi.id": false,
	} {
		if got := IsPlatformAdmin(name, entity.PlatformTenantID); got != want {
			t.Errorf("IsPlatformAdmin(%q) = %v, ingin %v", name, got, want)
		}
	}
	// Username tercantum tapi akun milik rental (termasuk rental bawaan):
	// bukan admin.
	for _, tenant := range []uuid.UUID{entity.DefaultTenantID, uuid.New()} {
		if IsPlatformAdmin("admin", tenant) || IsPlatformAdmin("sissi-admin", tenant) {
			t.Errorf("akun di rental %s tidak boleh jadi Admin Sissi", tenant)
		}
	}
	// PLATFORM_TENANT_ID lama tidak lagi dibaca.
	t.Setenv("PLATFORM_TENANT_ID", entity.DefaultTenantID.String())
	if IsPlatformAdmin("admin", entity.DefaultTenantID) {
		t.Error("PLATFORM_TENANT_ID tidak boleh menjadikan rental sebagai tenant platform")
	}
	if !PlatformAdminsConfigured() {
		t.Error("PLATFORM_ADMINS terisi seharusnya terkonfigurasi")
	}
	t.Setenv("PLATFORM_ADMINS", " , ")
	if IsPlatformAdmin("sissi-admin", entity.PlatformTenantID) || PlatformAdminsConfigured() {
		t.Error("PLATFORM_ADMINS kosong: tidak ada admin")
	}
}
