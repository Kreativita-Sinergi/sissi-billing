package entity

import (
	"time"

	"github.com/google/uuid"
)

// PackageItem adalah satu produk F&B yang termasuk dalam Paket Kombo.
type PackageItem struct {
	Id           uuid.UUID
	PackageId    uuid.UUID
	ProductId    uuid.UUID
	ProductName  string
	ProductPrice int64
	Qty          int
}

// Package adalah paket waktu prabayar. ConsoleType kosong = berlaku untuk
// semua jenis konsol. Items non-kosong = Paket Kombo (Main + F&B).
type Package struct {
	Id              uuid.UUID
	Name            string
	ConsoleType     string
	DurationMinutes int
	Price           int64
	IsActive        bool
	Items           []PackageItem
	CreatedAt       time.Time
	UpdatedAt       time.Time
}
