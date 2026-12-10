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
	// PcOfflineGraceMinutes: lama PC warnet tetap terbuka (sesi argo) saat
	// koneksi ke server putus.
	PcOfflineGraceMinutes int
	LoyaltyEnabled        bool
	LoyaltyEarnPerRp      int64
	LoyaltyPointValueRp   int64
	HasQris               bool
	QrisUpdatedAt         *time.Time
	UpdatedAt             time.Time
}
