package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	RoleOwner = "owner"
	RoleKasir = "kasir"

	// Stasiun yang boleh diatur akun kasir.
	ScopeAll     = "all"
	ScopeConsole = "console"
	ScopePC      = "pc"
)

// NormalizeScope: nilai tidak dikenal (atau kosong) = semua stasiun.
func NormalizeScope(s string) string {
	switch s {
	case ScopeConsole, ScopePC:
		return s
	}
	return ScopeAll
}

// ScopeAllows: akun dengan [scope] boleh mengatur stasiun jenis [kind].
func ScopeAllows(scope, kind string) bool {
	scope = NormalizeScope(scope)
	if scope == ScopeAll {
		return true
	}
	if kind == "" {
		kind = StationKindConsole
	}
	return scope == kind
}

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
	// StationScope: ScopeAll / ScopeConsole / ScopePC (hanya berlaku untuk kasir).
	StationScope string
	LastLoginAt  *time.Time
	CreatedAt    time.Time
	UpdatedAt    time.Time
}

// EffectiveScope: pemilik selalu boleh semua stasiun.
func (u User) EffectiveScope() string {
	if u.Role == RoleOwner {
		return ScopeAll
	}
	return NormalizeScope(u.StationScope)
}
