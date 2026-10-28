package service

import (
	"context"
	"net/http"
	"os"
	"strings"
	"time"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Kode error tenant (dibaca aplikasi kasir untuk menampilkan layar khusus).
const (
	CodeTenantSuspended = "TENANT_SUSPENDED"
	CodeTrialExpired    = "TRIAL_EXPIRED"
)

// TenantService dipakai middleware untuk mengetahui tenant tiap request dan
// apakah rental itu masih boleh memakai aplikasi.
type TenantService interface {
	// ForUser: tenant milik akun yang masih aktif. Error bila akun sudah
	// dihapus / dinonaktifkan (token lamanya ikut tidak berlaku).
	ForUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error)
	Find(ctx context.Context, id uuid.UUID) (entity.Tenant, error)
}

type tenantService struct{ tenants repository.TenantRepository }

func NewTenantService(tenants repository.TenantRepository) TenantService {
	return &tenantService{tenants: tenants}
}

func (s *tenantService) ForUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error) {
	t, err := s.tenants.FindByUser(ctx, userID)
	if repository.IsNoRows(err) {
		return t, helper.NewUnauthorized("Sesi login berakhir, silakan login ulang")
	}
	return t, err
}

func (s *tenantService) Find(ctx context.Context, id uuid.UUID) (entity.Tenant, error) {
	t, err := s.tenants.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return t, helper.NewUnauthorized("Rental tidak ditemukan")
	}
	return t, err
}

// ErrTenantSuspended: rental dinonaktifkan Sissi.
var ErrTenantSuspended = &helper.AppError{
	Status: http.StatusForbidden, Code: CodeTenantSuspended, Message: "Akun rental ini dinonaktifkan. Hubungi Sissi.",
}

// ErrTrialExpired hanya dipakai bila TRIAL_ENFORCE=true.
var ErrTrialExpired = &helper.AppError{
	Status: http.StatusPaymentRequired, Code: CodeTrialExpired,
	Message: "Masa uji coba sudah berakhir. Hubungi Sissi untuk berlangganan.",
}

// TrialEnforced: pemblokiran rental yang masa uji cobanya habis belum
// dinyalakan kecuali TRIAL_ENFORCE=true.
func TrialEnforced() bool {
	return strings.EqualFold(strings.TrimSpace(os.Getenv("TRIAL_ENFORCE")), "true")
}

// CheckTenantAccess: nil bila rental boleh memakai aplikasi sekarang.
func CheckTenantAccess(t entity.Tenant, now time.Time) error {
	if t.Status == entity.TenantSuspended {
		return ErrTenantSuspended
	}
	if TrialEnforced() && t.TrialExpired(now) {
		return ErrTrialExpired
	}
	return nil
}
