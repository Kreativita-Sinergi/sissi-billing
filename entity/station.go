package entity

import (
	"time"

	"github.com/google/uuid"
)

type Station struct {
	Id          uuid.UUID
	Code        string
	Name        string
	ConsoleType string
	RatePlanId  uuid.UUID
	SortOrder   int
	IsActive    bool
	Note        string
	CreatedAt   time.Time
	UpdatedAt   time.Time
}
