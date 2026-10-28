package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	TenantTrial     = "trial"
	TenantActive    = "active"
	TenantSuspended = "suspended"
)

// DefaultTenantID adalah rental bawaan: pemilik data yang sudah ada sebelum
// multi-tenant (lihat migrasi 000006) dan tujuan seeder di database baru.
var DefaultTenantID = uuid.MustParse("00000000-0000-0000-0000-000000000001")

// Jenis tenant. Rental = rental PlayStation pelanggan (termasuk rental
// bawaan). Platform = tenant internal tim Sissi (lihat migrasi 000007):
// tempat akun Admin Sissi, bukan rental, tanpa masa uji coba, dan tidak
// tampil di halaman Admin Sissi.
const (
	TenantKindRental   = "rental"
	TenantKindPlatform = "platform"
)

// PlatformTenantID: satu-satunya tenant berjenis platform.
var PlatformTenantID = uuid.MustParse("00000000-0000-0000-0000-0000000000ad")

// Tenant adalah satu rental PlayStation yang memakai Sissi Billing.
type Tenant struct {
	Id          uuid.UUID
	Name        string
	Status      string
	TrialEndsAt *time.Time
	Phone       string
	// Kind: TenantKindRental atau TenantKindPlatform.
	Kind      string
	CreatedAt time.Time
	UpdatedAt time.Time
}

// IsPlatform: tenant internal Admin Sissi, bukan rental.
func (t Tenant) IsPlatform() bool { return t.Kind == TenantKindPlatform }

// TrialExpired: masa uji coba sudah lewat.
func (t Tenant) TrialExpired(now time.Time) bool {
	return t.Status == TenantTrial && t.TrialEndsAt != nil && !now.Before(*t.TrialEndsAt)
}

// DaysLeft: sisa hari uji coba (dibulatkan ke atas, minimal 0). nil bila
// bukan masa uji coba.
func (t Tenant) DaysLeft(now time.Time) *int {
	if t.IsPlatform() || t.Status != TenantTrial || t.TrialEndsAt == nil {
		return nil
	}
	left := t.TrialEndsAt.Sub(now)
	days := 0
	if left > 0 {
		days = int((left + 24*time.Hour - 1) / (24 * time.Hour))
	}
	return &days
}

// TenantOverview: satu rental beserta pemilik, jumlah data, dan aktivitasnya.
// Hanya untuk halaman Admin Sissi (lihat repository.PlatformAdminRepository).
type TenantOverview struct {
	Tenant
	OwnerName     string
	OwnerUsername string
	// ContactPhone: HP/WhatsApp saat mendaftar, atau HP di pengaturan rental.
	ContactPhone  string
	Stations      int
	Devices       int
	Users         int
	LastSessionAt *time.Time
	LastLoginAt   *time.Time
	Sessions30d   int
	Revenue30d    int64
}

// TenantSummary: jumlah rental per status. Trial = masa uji coba yang masih
// berjalan; TrialExpired = status trial yang tanggalnya sudah lewat.
type TenantSummary struct {
	Total        int
	Trial        int
	TrialExpired int
	Active       int
	Suspended    int
}

// Filter status di daftar Admin Sissi (selain tiga status tenant).
const TenantFilterTrialExpired = "trial_expired"
