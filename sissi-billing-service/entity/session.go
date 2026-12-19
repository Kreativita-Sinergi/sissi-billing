package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	BillingOpen    = "open"
	BillingPackage = "package"

	SessionRunning   = "running"
	SessionPaused    = "paused"
	SessionEnded     = "ended"
	SessionPaid      = "paid"
	SessionCancelled = "cancelled"
)

type Session struct {
	Id              uuid.UUID
	Number          string
	StationId       uuid.UUID
	RatePlanId      *uuid.UUID
	PackageId       *uuid.UUID
	PackageName     string
	BillingMode     string
	Status          string
	CustomerName    string
	PricePerHour    int64
	MinMinutes      int
	RoundingMinutes int
	BookedMinutes   int
	BookedAmount    int64
	RentalAmount    int64
	StartedAt       time.Time
	EndsAt          *time.Time
	EndedAt         *time.Time
	PausedAt        *time.Time
	PausedSeconds   int64
	WarnedAt        *time.Time
	Note            string
	CreatedBy       *uuid.UUID
	MemberId        *uuid.UUID
	// MemberMinutes: menit yang diambil dari saldo waktu member saat sesi
	// dimulai (sudah dibayar saat membeli, jadi tidak ditagih lagi).
	// MemberMinutesReturned: sisa yang sudah dikembalikan ke member.
	MemberMinutes         int
	MemberMinutesReturned int
	// Prepaid: sesi dibayar di muka; selesai sendiri bila tidak ada
	// kekurangan saat waktu habis / distop. RentalPaid: sewa yang sudah
	// masuk transaksi.
	Prepaid    bool
	RentalPaid int64
	CreatedAt  time.Time
	UpdatedAt  time.Time
}

// IsActive: sesi masih menempati stasiun (belum dibayar / dibatalkan).
func (s Session) IsActive() bool {
	return s.Status == SessionRunning || s.Status == SessionPaused || s.Status == SessionEnded
}

// PlayedSeconds menghitung waktu main bersih (tanpa jeda) sampai [now] atau
// sampai sesi berakhir.
func (s Session) PlayedSeconds(now time.Time) int64 {
	until := now
	if s.EndedAt != nil {
		until = *s.EndedAt
	}
	paused := s.PausedSeconds
	if s.PausedAt != nil && s.EndedAt == nil {
		paused += int64(until.Sub(*s.PausedAt).Seconds())
	}
	played := int64(until.Sub(s.StartedAt).Seconds()) - paused
	if played < 0 {
		return 0
	}
	return played
}

// RemainingSeconds hanya bermakna untuk sesi paket.
func (s Session) RemainingSeconds(now time.Time) *int64 {
	if s.BillingMode != BillingPackage {
		return nil
	}
	left := int64(s.BookedMinutes)*60 - s.PlayedSeconds(now)
	if left < 0 {
		left = 0
	}
	return &left
}

type SessionEvent struct {
	Id          uuid.UUID
	SessionId   uuid.UUID
	StationId   uuid.UUID
	StationName string
	Type        string
	Message     string
	UserName    string
	CreatedAt   time.Time
}

type SessionOrder struct {
	Id          uuid.UUID
	SessionId   uuid.UUID
	ProductId   uuid.UUID
	ProductName string
	Price       int64
	Qty         int
	Note        string
	IsCombo     bool
	// TransactionId: transaksi yang sudah membayar pesanan ini (nil = belum).
	TransactionId *uuid.UUID
	CreatedAt     time.Time
}
