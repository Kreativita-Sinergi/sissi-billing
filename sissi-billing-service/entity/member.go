package entity

import (
	"time"

	"github.com/google/uuid"
)

const (
	LedgerTopup   = "topup"
	LedgerPayment = "payment"
	LedgerRefund  = "refund"
	LedgerAdjust  = "adjust"

	PaymentBalance = "balance"

	PointEarn       = "earn"
	PointRedeem     = "redeem"
	PointAdjust     = "adjust"
	PointVoidRefund = "void_refund"
)

type Member struct {
	Id            uuid.UUID
	Code          string
	Name          string
	Phone         string
	Balance       int64
	LoyaltyPoints int64
	// TimeMinutes: sisa saldo waktu main yang sudah dibeli.
	TimeMinutes int
	Note        string
	IsActive    bool
	CreatedAt   time.Time
	UpdatedAt   time.Time
}

type MemberPointLedger struct {
	Id            uuid.UUID
	MemberId      uuid.UUID
	TransactionId *uuid.UUID
	Delta         int64
	BalanceAfter  int64
	Kind          string
	Note          string
	UserName      string
	CreatedAt     time.Time
}

type MemberStats struct {
	Visits     int64
	TotalSpent int64
	LastVisit  *time.Time
}

type MemberLedger struct {
	Id            uuid.UUID
	MemberId      uuid.UUID
	Type          string
	Amount        int64
	Bonus         int64
	BalanceAfter  int64
	PaymentMethod string
	Paid          int64
	TransactionId *uuid.UUID
	ShiftId       *uuid.UUID
	Note          string
	UserName      string
	CreatedAt     time.Time
}

// Jenis mutasi saldo waktu member.
const (
	TimeBuy    = "buy"
	TimeUse    = "use"
	TimeReturn = "return"
	TimeAdjust = "adjust"
	TimeVoid   = "void"
)

type MemberTimeLedger struct {
	Id            uuid.UUID
	MemberId      uuid.UUID
	Kind          string
	DeltaMinutes  int
	BalanceAfter  int
	TransactionId *uuid.UUID
	SessionId     *uuid.UUID
	Note          string
	UserName      string
	CreatedAt     time.Time
}
