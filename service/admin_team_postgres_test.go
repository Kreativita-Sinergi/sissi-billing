package service

import (
	"context"
	"net/http"
	"testing"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"
	"sissi-billing/seeder"

	"github.com/google/uuid"
)

// TestAdminTeamLastAdmin: lewat HTTP pemanggil selalu admin aktif sehingga
// aturan "minimal satu admin aktif" hanya terpicu bila ada balapan (dua admin
// saling menonaktifkan). Di sini aktornya bukan akun aktif supaya aturannya
// teruji langsung.
func TestAdminTeamLastAdmin(t *testing.T) {
	e := newTestEnv(t)
	ctx := helper.WithTenant(context.Background(), entity.PlatformTenantID)
	if _, err := seeder.CreatePlatformAdmin(ctx, e.db, "sissi-admin", "", false, "admin-sissi-kuat-1"); err != nil {
		t.Fatal(err)
	}
	only := e.id(t, `SELECT id FROM users WHERE username='sissi-admin'`)
	platformRepo := repository.NewPlatformRepository(e.db)
	svc := NewAdminService(repository.NewTxManager(e.db), repository.NewPlatformAdminRepository(e.db), platformRepo,
		NewPlatformService(platformRepo), repository.NewTenantRepository(e.db), repository.NewUserRepository(e.db),
		repository.NewDeviceRepository(e.db), e.hub)
	ghost := helper.Actor{Id: uuid.New(), Name: "Hantu"}

	_, err := svc.SetTeamMemberActive(ctx, ghost, only, false)
	wantStatus(t, err, http.StatusBadRequest, "nonaktifkan admin terakhir")
	wantStatus(t, svc.DeleteTeamMember(ctx, ghost, only), http.StatusBadRequest, "hapus admin terakhir")
	if err.Error() != "Minimal harus ada satu Admin Sissi aktif" {
		t.Fatalf("pesan: %q", err.Error())
	}
	// Reset password admin lain tetap boleh walau ia satu-satunya.
	if _, err := svc.ResetTeamMemberPassword(ctx, ghost, only); err != nil {
		t.Fatal(err)
	}

	// Dengan admin aktif kedua, admin pertama boleh dinonaktifkan; lalu
	// admin kedua menjadi yang terakhir.
	created, err := svc.AddTeamMember(ctx, ghost, request.AdminTeamRequest{Name: "Rina", Username: "rina"})
	if err != nil {
		t.Fatal(err)
	}
	second := e.id(t, `SELECT id FROM users WHERE username='rina'`)
	if created.Password == "" {
		t.Fatal("password sementara harus dikirim")
	}
	if _, err := svc.SetTeamMemberActive(ctx, ghost, only, false); err != nil {
		t.Fatal(err)
	}
	wantStatus(t, svc.DeleteTeamMember(ctx, ghost, second), http.StatusBadRequest, "hapus admin aktif terakhir")
	// Admin nonaktif boleh dihapus (tidak mengurangi admin aktif).
	if err := svc.DeleteTeamMember(ctx, ghost, only); err != nil {
		t.Fatal(err)
	}
	// Akun sendiri selalu ditolak.
	self := helper.Actor{Id: second, Name: "Rina"}
	_, err = svc.SetTeamMemberActive(ctx, self, second, false)
	wantStatus(t, err, http.StatusBadRequest, "nonaktifkan diri sendiri")
}
