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

// Tenant adalah satu rental PlayStation yang memakai Sissi Billing.
type Tenant struct {
	Id          uuid.UUID
	Name        string
	Status      string
	TrialEndsAt *time.Time
	Phone       string
	CreatedAt   time.Time
	UpdatedAt   time.Time
}

// TrialExpired: masa uji coba sudah lewat.
func (t Tenant) TrialExpired(now time.Time) bool {
	return t.Status == TenantTrial && t.TrialEndsAt != nil && !now.Before(*t.TrialEndsAt)
}

// DaysLeft: sisa hari uji coba (dibulatkan ke atas, minimal 0). nil bila
// bukan masa uji coba.
func (t Tenant) DaysLeft(now time.Time) *int {
	if t.Status != TenantTrial || t.TrialEndsAt == nil {
		return nil
	}
	left := t.TrialEndsAt.Sub(now)
	days := 0
	if left > 0 {
		days = int((left + 24*time.Hour - 1) / (24 * time.Hour))
	}
	return &days
}
