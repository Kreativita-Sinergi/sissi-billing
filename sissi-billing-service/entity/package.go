package entity

import (
	"time"

	"github.com/google/uuid"
)

// Package adalah paket waktu prabayar. ConsoleType kosong = berlaku untuk
// semua jenis konsol.
type Package struct {
	Id              uuid.UUID
	Name            string
	ConsoleType     string
	DurationMinutes int
	Price           int64
	IsActive        bool
	CreatedAt       time.Time
	UpdatedAt       time.Time
}
