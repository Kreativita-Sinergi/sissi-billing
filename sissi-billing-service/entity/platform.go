package entity

import (
	"encoding/json"
	"time"

	"github.com/google/uuid"
)

// ── Langganan ────────────────────────────────────────────────────────────

// Metode pembayaran langganan.
const (
	PayCash     = "cash"
	PayTransfer = "transfer"
	PayQris     = "qris"
)

// SubscriptionPayment: satu pembayaran langganan rental yang dicatat Admin
// Sissi. PeriodStart/PeriodEnd = masa yang dibayar (lihat migrasi 000008).
type SubscriptionPayment struct {
	Id             uuid.UUID
	TenantId       uuid.UUID
	Amount         int64
	Months         int
	Plan           string
	Method         string
	PaidAt         time.Time
	Note           string
	PeriodStart    time.Time
	PeriodEnd      time.Time
	PrevStatus     string
	RecordedBy     *uuid.UUID
	RecordedByName string
	CreatedAt      time.Time
}

// ── Bantuan pemilik ──────────────────────────────────────────────────────

// TenantNote: catatan internal tim Sissi tentang satu rental.
type TenantNote struct {
	Id        uuid.UUID
	TenantId  uuid.UUID
	Body      string
	Author    string
	AuthorId  *uuid.UUID
	CreatedAt time.Time
}

// AdminStation: stasiun rental untuk halaman Admin Sissi (hanya baca).
// SessionStatus = status sesi yang sedang berjalan ("" bila kosong).
type AdminStation struct {
	Id            uuid.UUID
	Code          string
	Name          string
	ConsoleType   string
	IsActive      bool
	SessionStatus string
}

// AdminDevice: TV rental untuk halaman Admin Sissi (hanya baca).
type AdminDevice struct {
	Id          uuid.UUID
	Name        string
	Model       string
	AppVersion  string
	LastSeenAt  *time.Time
	StationName string
}

// ── Pengumuman & pengaturan platform ─────────────────────────────────────

const (
	AnnouncementInfo    = "info"
	AnnouncementWarning = "warning"
	AnnouncementDanger  = "danger"
)

// Announcement: pengumuman tim Sissi untuk semua rental.
type Announcement struct {
	Id        uuid.UUID
	Title     string
	Body      string
	Level     string
	StartsAt  time.Time
	EndsAt    *time.Time
	IsActive  bool
	CreatedBy string
	CreatedAt time.Time
	UpdatedAt time.Time
}

// Keadaan pengumuman menurut waktu.
const (
	AnnouncementStateActive    = "active"
	AnnouncementStateScheduled = "scheduled"
	AnnouncementStateEnded     = "ended"
	AnnouncementStateInactive  = "inactive"
)

// State: inactive (dimatikan) · scheduled (belum mulai) · ended · active.
func (a Announcement) State(now time.Time) string {
	switch {
	case !a.IsActive:
		return AnnouncementStateInactive
	case now.Before(a.StartsAt):
		return AnnouncementStateScheduled
	case a.EndsAt != nil && !now.Before(*a.EndsAt):
		return AnnouncementStateEnded
	}
	return AnnouncementStateActive
}

// PlatformSettings: satu baris pengaturan platform. TrialDays nil = belum
// diatur (pakai env TRIAL_DAYS / 14).
type PlatformSettings struct {
	TrialDays       *int
	ContactWhatsapp string
	ContactEmail    string
	PricingNote     string
	ShowPricing     bool
	EnforceExpiry   bool
	UpdatedAt       *time.Time
	UpdatedBy       string
}

// ── Log aktivitas admin ──────────────────────────────────────────────────

// AuditEntry: satu perubahan yang dilakukan Admin Sissi.
type AuditEntry struct {
	Id         uuid.UUID
	ActorId    *uuid.UUID
	ActorName  string
	Action     string
	TenantId   *uuid.UUID
	TenantName string
	Target     string
	Detail     json.RawMessage
	CreatedAt  time.Time
}
