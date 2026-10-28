package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	BookingBooked    = "booked"
	BookingCheckedIn = "checked_in"
	BookingCancelled = "cancelled"
	BookingNoShow    = "no_show"
)

type Booking struct {
	Id              uuid.UUID
	StationId       uuid.UUID
	StationName     string
	MemberId        *uuid.UUID
	CustomerName    string
	Phone           string
	StartAt         time.Time
	DurationMinutes int
	PackageId       *uuid.UUID
	PackageName     string
	Status          string
	SessionId       *uuid.UUID
	Note            string
	CreatedBy       string
	CreatedAt       time.Time
	UpdatedAt       time.Time
}

func (b Booking) EndAt() time.Time {
	return b.StartAt.Add(time.Duration(b.DurationMinutes) * time.Minute)
}
