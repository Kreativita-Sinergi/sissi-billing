package helper

import (
	"testing"

	"github.com/google/uuid"
)

func TestIsPlatformAdmin(t *testing.T) {
	t.Setenv("PLATFORM_ADMINS", " Admin , ops@Sissi.id,,")
	for name, want := range map[string]bool{
		"admin": true, "ADMIN": true, " admin ": true, "ops@sissi.id": true,
		"kasir": false, "": false, "adm": false, "admin,ops@sissi.id": false,
	} {
		if got := IsPlatformAdmin(name, PlatformTenantID()); got != want {
			t.Errorf("IsPlatformAdmin(%q) = %v, ingin %v", name, got, want)
		}
	}
	// Username cocok tapi akun milik rental lain: bukan admin.
	if IsPlatformAdmin("admin", uuid.New()) {
		t.Error("akun 'admin' di rental lain tidak boleh jadi Admin Sissi")
	}
	if !PlatformAdminsConfigured() {
		t.Error("PLATFORM_ADMINS terisi seharusnya terkonfigurasi")
	}
	t.Setenv("PLATFORM_ADMINS", " , ")
	if IsPlatformAdmin("admin", PlatformTenantID()) || PlatformAdminsConfigured() {
		t.Error("PLATFORM_ADMINS kosong: tidak ada admin")
	}
}
