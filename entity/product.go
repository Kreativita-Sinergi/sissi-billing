package entity

import (
	"time"

	"github.com/google/uuid"
)

type Product struct {
	Id        uuid.UUID
	Name      string
	Category  string
	Price     int64
	Stock     *int
	IsActive  bool
	CreatedAt time.Time
	UpdatedAt time.Time
}
