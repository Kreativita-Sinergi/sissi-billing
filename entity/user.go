package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	RoleOwner = "owner"
	RoleKasir = "kasir"
)

type User struct {
	Id           uuid.UUID
	TenantId     uuid.UUID
	Name         string
	Username     string
	PasswordHash string
	Role         string
	IsActive     bool
	// MustChangePassword: password sementara dari Admin Sissi; wajib diganti
	// saat login berikutnya.
	MustChangePassword bool
	LastLoginAt        *time.Time
	CreatedAt          time.Time
	UpdatedAt          time.Time
}
