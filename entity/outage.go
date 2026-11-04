package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	OutagePending     = "pending"
	OutageCompensated = "compensated"
	OutageCharged     = "charged"
)

// Outage: satu kejadian server mati yang menjeda sesi berjalan sebuah rental.
type Outage struct {
	Id         uuid.UUID
	StartedAt  time.Time
	EndedAt    time.Time
	Status     string
	ResolvedBy string
	ResolvedAt *time.Time
	CreatedAt  time.Time
}

// OutageSession: sesi yang dijeda otomatis oleh sebuah [Outage].
type OutageSession struct {
	OutageId     uuid.UUID
	SessionId    uuid.UUID
	StationId    uuid.UUID
	StationName  string
	BillingMode  string
	CustomerName string
	Status       string
	PausedAt     *time.Time
}

// Held: sesi masih dalam jeda otomatis dari outage yang dimulai [startedAt]
// (belum dilanjutkan / dihentikan kasir satu per satu).
func (s OutageSession) Held(startedAt time.Time) bool {
	return s.Status == SessionPaused && s.PausedAt != nil && s.PausedAt.Equal(startedAt)
}
