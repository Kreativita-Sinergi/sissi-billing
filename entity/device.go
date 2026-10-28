package entity

import (
	"time"

	"github.com/google/uuid"
)

type Device struct {
	Id         uuid.UUID
	Name       string
	TokenHash  string
	PairCode   *string
	StationId  *uuid.UUID
	Model      string
	AppVersion string
	IpAddress  string
	LastSeenAt *time.Time
	PairedAt   *time.Time
	CreatedAt  time.Time
	UpdatedAt  time.Time
}

const (
	CallHelp   = "help"
	CallOrder  = "order"
	CallExtend = "extend"
	CallOther  = "other"
)

// CallPayload adalah isi terstruktur panggilan dari TV.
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
	DeviceId    uuid.UUID
	StationId   *uuid.UUID
	StationName string
	Kind        string
	Message     string
	Payload     CallPayload
	Status      string
	HandledBy   string
	CreatedAt   time.Time
	HandledAt   *time.Time
}
