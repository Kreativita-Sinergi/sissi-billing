package entity

import "time"

type Setting struct {
	BusinessName       string
	Address            string
	Phone              string
	WarnBeforeMinutes  int
	TaxPercent         float64
	ReceiptFooter      string
	IdleMessage        string
	BookingHoldMinutes int
	HasQris            bool
	QrisUpdatedAt      *time.Time
	UpdatedAt          time.Time
}
