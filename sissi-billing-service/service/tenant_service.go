package service

import (
	"context"
	"errors"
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
	CodeTenantSuspended     = "TENANT_SUSPENDED"
	CodeTrialExpired        = "TRIAL_EXPIRED"
	CodeSubscriptionExpired = "SUBSCRIPTION_EXPIRED"
)

// TenantService dipakai middleware untuk mengetahui tenant tiap request dan
// apakah rental itu masih boleh memakai aplikasi.
type TenantService interface {
	// ForUser: tenant milik akun yang masih aktif. Error bila akun sudah
	// dihapus / dinonaktifkan (token lamanya ikut tidak berlaku).
	ForUser(ctx context.Context, userID uuid.UUID) (entity.Tenant, error)
	Find(ctx context.Context, id uuid.UUID) (entity.Tenant, error)
	// UserScope: stasiun yang boleh diatur akun kasir (all · console · pc).
	UserScope(ctx context.Context, userID uuid.UUID) (string, error)
	// CheckAccess: nil bila rental boleh memakai aplikasi sekarang. Error
	// ErrTenantSuspended selalu; ErrTrialExpired / ErrSubscriptionExpired
	// hanya bila pemblokiran menyala (pengaturan platform enforce_expiry
	// atau env TRIAL_ENFORCE=true). Middleware hanya memberlakukan dua error
	// terakhir pada perubahan data (lihat IsExpiryError).
	CheckAccess(ctx context.Context, t entity.Tenant, now time.Time) error
}

// ExpiryPolicy: sumber keputusan pemblokiran (PlatformService).
type ExpiryPolicy interface {
	EnforceExpiry(ctx context.Context) bool
}

type tenantService struct {
	tenants repository.TenantRepository
	policy  ExpiryPolicy
}

// NewTenantService: policy nil = hanya env TRIAL_ENFORCE yang dipakai.
func NewTenantService(tenants repository.TenantRepository, policy ExpiryPolicy) TenantService {
	return &tenantService{tenants: tenants, policy: policy}
}

func (s *tenantService) CheckAccess(ctx context.Context, t entity.Tenant, now time.Time) error {
	if t.Status == entity.TenantSuspended {
		return ErrTenantSuspended
	}
	enforce := TrialEnforced()
	if !enforce && s.policy != nil && (t.TrialExpired(now) || t.SubscriptionExpired(now)) {
		// Pengaturan hanya dibaca untuk rental yang memang sudah habis.
		enforce = s.policy.EnforceExpiry(ctx)
	}
	return CheckTenantAccess(t, now, enforce)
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

// ErrTrialExpired / ErrSubscriptionExpired hanya dipakai bila pemblokiran
// menyala (lihat TenantService.CheckAccess).
var ErrTrialExpired = &helper.AppError{
	Status: http.StatusPaymentRequired, Code: CodeTrialExpired,
	Message: "Masa uji coba sudah berakhir. Hubungi Sissi untuk berlangganan.",
}

var ErrSubscriptionExpired = &helper.AppError{
	Status: http.StatusPaymentRequired, Code: CodeSubscriptionExpired,
	Message: "Langganan rental ini sudah berakhir. Hubungi Sissi untuk memperpanjang.",
}

// TrialEnforced: env TRIAL_ENFORCE=true memaksa pemblokiran menyala (apa pun
// pengaturan platform enforce_expiry). Nilai lain tidak mematikan pengaturan.
func TrialEnforced() bool {
	return strings.EqualFold(strings.TrimSpace(os.Getenv("TRIAL_ENFORCE")), "true")
}

// IsExpiryError: error karena trial / langganan habis (bukan suspended).
func IsExpiryError(err error) bool {
	return errors.Is(err, ErrTrialExpired) || errors.Is(err, ErrSubscriptionExpired)
}

// CheckTenantAccess: nil bila rental boleh memakai aplikasi sekarang.
// enforce = trial / langganan habis diblokir.
func CheckTenantAccess(t entity.Tenant, now time.Time, enforce bool) error {
	if t.Status == entity.TenantSuspended {
		return ErrTenantSuspended
	}
	if !enforce {
		return nil
	}
	switch t.Access(now) {
	case entity.AccessTrialExpired:
		return ErrTrialExpired
	case entity.AccessSubscriptionExpired:
		return ErrSubscriptionExpired
	}
	return nil
}

func (s *tenantService) UserScope(ctx context.Context, userID uuid.UUID) (string, error) {
	return s.tenants.UserScope(ctx, userID)
}
