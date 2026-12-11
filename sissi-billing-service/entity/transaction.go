package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	PaymentCash     = "cash"
	PaymentQris     = "qris"
	PaymentTransfer = "transfer"
	PaymentDebit    = "debit"
)

type Transaction struct {
	Id             uuid.UUID
	Number         string
	SessionId      *uuid.UUID
	StationName    string
	CustomerName   string
	RentalAmount   int64
	FnbAmount      int64
	Discount       int64
	Tax            int64
	Total          int64
	Paid           int64
	ChangeAmount   int64
	PaymentMethod  string
	PlaySeconds    int64
	Status         string
	Note           string
	CashierId      *uuid.UUID
	CashierName    string
	ShiftId        *uuid.UUID
	MemberId       *uuid.UUID
	PointsEarned   int64
	PointsRedeemed int64
	PointsDiscount int64
	// MemberTimeMinutes: menit saldo waktu member yang dibeli di transaksi ini.
	MemberTimeMinutes int
	CreatedAt         time.Time
	VoidedAt          *time.Time
}

type TransactionItem struct {
	Id            uuid.UUID
	TransactionId uuid.UUID
	Kind          string
	ProductId     *uuid.UUID
	Name          string
	Qty           int
	Price         int64
	Subtotal      int64
}
