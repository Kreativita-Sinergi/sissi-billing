package entity

import (
	"time"

	"github.com/google/uuid"
)

// Jenis perangkat klien.
const (
	DeviceKindTV = "tv"
	DeviceKindPC = "pc"
)

// StationKindFor: jenis stasiun yang boleh dipegang perangkat jenis ini.
func StationKindFor(deviceKind string) string {
	if deviceKind == DeviceKindPC {
		return StationKindPC
	}
	return StationKindConsole
}

// Perintah jarak jauh untuk PC warnet.
const (
	PcCommandLock     = "lock"
	PcCommandUnlock   = "unlock"
	PcCommandRestart  = "restart"
	PcCommandShutdown = "shutdown"
	PcCommandLogoff   = "logoff"
)

// DeviceSpecs dilaporkan aplikasi PC sendiri.
type DeviceSpecs struct {
	Hostname string  `json:"hostname,omitempty"`
	Os       string  `json:"os,omitempty"`
	Cpu      string  `json:"cpu,omitempty"`
	RamGb    float64 `json:"ram_gb,omitempty"`
	Gpu      string  `json:"gpu,omitempty"`
	Mac      string  `json:"mac,omitempty"`
}

type Device struct {
	Id uuid.UUID
	// Kind: DeviceKindTV atau DeviceKindPC.
	Kind  string
	Specs DeviceSpecs
	// TenantId nil = TV belum dipasangkan ke rental mana pun.
	TenantId   *uuid.UUID
	Name       string
	TokenHash  string
	PairCode   *string
	StationId  *uuid.UUID
	Model      string
	AppVersion string
	IpAddress  string
	// HdmiInputs dilaporkan TV sendiri; HdmiInputId dipilih kasir ("" = otomatis).
	HdmiInputs  []HdmiInput
	HdmiInputId string
	TvControl   TvControl
	LastSeenAt  *time.Time
	PairedAt    *time.Time
	CreatedAt   time.Time
	UpdatedAt   time.Time
}

// HdmiInput adalah satu input HDMI di TV (id dari TvInputManager Android).
type HdmiInput struct {
	Id    string `json:"id"`
	Label string `json:"label"`
}

const (
	CallHelp   = "help"
	CallOrder  = "order"
	CallExtend = "extend"
	CallOther  = "other"

	CallSourceDevice = "device"
	CallSourceQR     = "qr"
)

// CallPayload adalah isi terstruktur panggilan dari TV atau QR meja.
type CallPayload struct {
	Items       []CallItem `json:"items,omitempty"`
	PackageId   *uuid.UUID `json:"package_id,omitempty"`
	PackageName string     `json:"package_name,omitempty"`
	Minutes     int        `json:"minutes,omitempty"`
}

type CallItem struct {
	ProductId uuid.UUID `json:"product_id"`
	Name      string    `json:"name"`
	Qty       int       `json:"qty"`
	Price     int64     `json:"price"`
}

type DeviceCall struct {
	Id          uuid.UUID
	DeviceId    *uuid.UUID
	StationId   *uuid.UUID
	StationName string
	Source      string
	Kind        string
	Message     string
	Payload     CallPayload
	Status      string
	HandledBy   string
	CreatedAt   time.Time
	HandledAt   *time.Time
}
