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
	// EnableConsole / EnablePc: billing PlayStation dan PC warnet yang
	// dipakai rental ini (minimal salah satu menyala).
	EnableConsole bool
	EnablePc      bool
	// PrepayPackages: kasir meminta bayar dulu sebelum sesi paket dimulai.
	PrepayPackages bool
	HasQris        bool
	QrisUpdatedAt  *time.Time
	// TvBackground: "" = animasi bawaan, id gambar bawaan (mis. "nebula"),
	// atau TvBackgroundCustom = gambar upload rental.
	TvBackground    string
	TvBackgroundDim int
	// TvImageUpdatedAt: kapan gambar upload terakhir diganti (nil = belum ada).
	TvImageUpdatedAt *time.Time
	UpdatedAt        time.Time
}

// TvBackgroundCustom: background layar TV memakai gambar upload rental.
const TvBackgroundCustom = "custom"
