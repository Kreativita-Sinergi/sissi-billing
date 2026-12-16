package service

import (
	"fmt"
	"slices"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
)

// packageOpen: apakah paket boleh dimulai pada waktu t (zona waktu bisnis).
func packageOpen(p entity.Package, t time.Time) bool {
	if len(p.AvailableDays) == 0 {
		return true
	}
	days := make([]int, len(p.AvailableDays))
	for i, d := range p.AvailableDays {
		days[i] = int(d)
	}
	return helper.RateRule{Days: days, StartMinute: p.AvailableStart, EndMinute: p.AvailableEnd}.Matches(t)
}

// checkPackageOpen: t kosong = sekarang.
func checkPackageOpen(p entity.Package, t time.Time) error {
	if t.IsZero() {
		t = time.Now()
	}
	if packageOpen(p, t) {
		return nil
	}
	return helper.NewBadRequest(fmt.Sprintf("%s hanya berlaku untuk mulai main %s", p.Name, packageWindowLabel(p)))
}

var dayNames = []string{"Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"}

func packageWindowLabel(p entity.Package) string {
	days := slices.Clone(p.AvailableDays)
	slices.Sort(days)
	var label string
	switch {
	case len(days) == 7:
		label = "setiap hari"
	case len(days) > 2 && int(days[len(days)-1]-days[0]) == len(days)-1:
		label = dayNames[days[0]-1] + "–" + dayNames[days[len(days)-1]-1]
	default:
		names := make([]string, len(days))
		for i, d := range days {
			names[i] = dayNames[d-1]
		}
		label = strings.Join(names, ", ")
	}
	if p.AvailableStart == p.AvailableEnd {
		return label
	}
	return fmt.Sprintf("%s jam %02d.%02d–%02d.%02d", label, p.AvailableStart/60, p.AvailableStart%60, p.AvailableEnd/60, p.AvailableEnd%60)
}

// applyPackageWindow mengisi hari & jam berlaku dari isian kasir.
// AvailableDays nil (aplikasi versi lama) = nilai di p dibiarkan.
func applyPackageWindow(p *entity.Package, in request.PackageRequest) error {
	if in.AvailableDays == nil {
		return nil
	}
	days := slices.Clone(*in.AvailableDays)
	slices.Sort(days)
	p.AvailableDays = slices.Compact(days)
	if len(p.AvailableDays) == 0 {
		p.AvailableStart, p.AvailableEnd = 0, 0
		return nil
	}
	p.AvailableStart, p.AvailableEnd = in.AvailableStart, in.AvailableEnd%1440
	if p.AvailableStart == p.AvailableEnd && p.AvailableStart != 0 {
		return helper.NewBadRequest("Jam mulai dan selesai paket tidak boleh sama")
	}
	return nil
}
