package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	ShiftOpen   = "open"
	ShiftClosed = "closed"
)

type Shift struct {
	Id           uuid.UUID
	UserId       *uuid.UUID
	UserName     string
	Status       string
	OpeningCash  int64
	ClosingCash  *int64
	ExpectedCash *int64
	CashSales    int64
	NonCashSales int64
	Transactions int
	Note         string
	ClosedBy     string
	OpenedAt     time.Time
	ClosedAt     *time.Time
}

// ShiftTotals adalah penjualan lunas yang tercatat di sebuah shift.
type ShiftTotals struct {
	CashSales    int64
	NonCashSales int64
	Transactions int
	Voided       int
	ByMethod     map[string]int64
}
