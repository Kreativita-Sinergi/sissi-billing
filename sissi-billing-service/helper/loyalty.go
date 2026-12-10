package helper

import (
	"regexp"
	"strings"
)

var nonSlugChars = regexp.MustCompile(`[^a-z0-9]+`)

// Slugify mengubah nama rental menjadi slug URL yang aman (huruf kecil,
// angka, dan tanda hubung).
func Slugify(name string) string {
	s := strings.ToLower(strings.TrimSpace(name))
	s = nonSlugChars.ReplaceAllString(s, "-")
	s = strings.Trim(s, "-")
	if len(s) > 48 {
		s = strings.Trim(s[:48], "-")
	}
	if s == "" {
		return "rental"
	}
	return s
}

// CalculateEarnedPoints menghitung poin loyalitas dari total pembayaran.
// earnPerRp = berapa rupiah belanja untuk mendapat 1 poin (mis. 10000).
func CalculateEarnedPoints(paidTotal, earnPerRp int64) int64 {
	if paidTotal <= 0 || earnPerRp <= 0 {
		return 0
	}
	return paidTotal / earnPerRp
}

// CalculatePointRedemption menghitung jumlah poin yang benar-benar terpakai dan
// potongan rupiahnya, dibatasi agar tidak melebihi saldo poin maupun sisa tagihan.
func CalculatePointRedemption(requestedPoints, availablePoints, pointValueRp, maxDiscountRp int64) (usedPoints, discountRp int64) {
	if requestedPoints <= 0 || availablePoints <= 0 || pointValueRp <= 0 || maxDiscountRp <= 0 {
		return 0, 0
	}
	pts := requestedPoints
	if pts > availablePoints {
		pts = availablePoints
	}
	maxUsefulPts := (maxDiscountRp + pointValueRp - 1) / pointValueRp
	if pts > maxUsefulPts {
		pts = maxUsefulPts
	}
	disc := pts * pointValueRp
	if disc > maxDiscountRp {
		disc = maxDiscountRp
	}
	return pts, disc
}
