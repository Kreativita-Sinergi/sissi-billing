package entity

import (
	"time"

	"github.com/google/uuid"
)

// RatePlan adalah tarif per jam untuk sesi argo (billing_mode = open).
type RatePlan struct {
	Id              uuid.UUID
	Name            string
	ConsoleType     string
	PricePerHour    int64
	MinMinutes      int
	RoundingMinutes int
	IsActive        bool
	CreatedAt       time.Time
	UpdatedAt       time.Time
}

// RateRule menimpa harga per jam rate plan pada hari & jam tertentu
// (happy hour, tarif malam). Lihat helper.RateRule untuk aturan cocoknya.
type RateRule struct {
	Id           uuid.UUID
	RatePlanId   uuid.UUID
	Name         string
	Days         []int32
	StartMinute  int
	EndMinute    int
	PricePerHour int64
	IsActive     bool
	CreatedAt    time.Time
}

type SessionPause struct {
	SessionId uuid.UUID
	PausedAt  time.Time
	ResumedAt *time.Time
}
