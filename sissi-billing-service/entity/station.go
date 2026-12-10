package entity

import (
	"time"

	"github.com/google/uuid"
)

// Jenis stasiun.
const (
	StationKindConsole = "console"
	StationKindPC      = "pc"
)

type Station struct {
	Id   uuid.UUID
	Code string
	Name string
	// Kind: StationKindConsole (PlayStation + TV) atau StationKindPC (PC warnet).
	Kind string
	// ConsoleType: kelas stasiun untuk tarif & paket — PS4/PS5 untuk konsol,
	// mis. "PC Reguler" / "PC VIP" untuk PC.
	ConsoleType string
	RatePlanId  uuid.UUID
	SortOrder   int
	IsActive    bool
	Note        string
	CreatedAt   time.Time
	UpdatedAt   time.Time
}
