package helper

import (
	"os"
	"time"
	_ "time/tzdata" // Windows tidak selalu punya database zona waktu.
)

// Location adalah zona waktu bisnis (default Asia/Jakarta). Jam pada aturan
// tarif selalu dibaca di zona ini, bukan zona komputer server.
var Location = func() *time.Location {
	name := os.Getenv("APP_TIMEZONE")
	if name == "" {
		name = "Asia/Jakarta"
	}
	if loc, err := time.LoadLocation(name); err == nil {
		return loc
	}
	return time.Local
}()

// RateRule menimpa harga dasar pada hari & jam tertentu.
type RateRule struct {
	Name         string
	Days         []int // ISO weekday: 1 = Senin … 7 = Minggu
	StartMinute  int   // menit sejak tengah malam
	EndMinute    int   // < StartMinute = melewati tengah malam
	PricePerHour int64
}

func isoWeekday(t time.Time) int {
	d := int(t.Weekday())
	if d == 0 {
		return 7
	}
	return d
}

func hasDay(days []int, d int) bool {
	for _, x := range days {
		if x == d {
			return true
		}
	}
	return false
}

func (r RateRule) window() int {
	if r.EndMinute > r.StartMinute {
		return r.EndMinute - r.StartMinute
	}
	return 1440 - r.StartMinute + r.EndMinute
}

// Matches: apakah aturan berlaku pada waktu t. Untuk aturan yang melewati
// tengah malam, bagian setelah 00:00 mengikuti hari sebelumnya (Jumat
// 22:00–02:00 juga berlaku Sabtu 01:00).
func (r RateRule) Matches(t time.Time) bool {
	t = t.In(Location)
	m := t.Hour()*60 + t.Minute()
	d := isoWeekday(t)
	if r.EndMinute > r.StartMinute {
		return hasDay(r.Days, d) && m >= r.StartMinute && m < r.EndMinute
	}
	prev := d - 1
	if prev == 0 {
		prev = 7
	}
	return (hasDay(r.Days, d) && m >= r.StartMinute) || (hasDay(r.Days, prev) && m < r.EndMinute)
}

// PriceAt: harga per jam pada waktu t. Bila beberapa aturan cocok, yang
// jendelanya paling sempit (paling spesifik) menang.
func PriceAt(t time.Time, base int64, rules []RateRule) (int64, string) {
	best := -1
	for i, r := range rules {
		if r.Matches(t) && (best < 0 || r.window() < rules[best].window()) {
			best = i
		}
	}
	if best < 0 {
		return base, ""
	}
	return rules[best].PricePerHour, rules[best].Name
}

// Interval waktu main (tanpa jeda).
type Interval struct{ From, To time.Time }

// TimedRentalAmount menghitung argo menit demi menit: tiap menit main ditagih
// dengan harga yang berlaku saat menit itu dimulai. Minimum dan pembulatan
// sama dengan RentalAmount; menit tambahan akibat pembulatan ditagih dengan
// harga menit terakhir. Tanpa aturan, hasilnya sama persis dengan
// RentalAmount.
func TimedRentalAmount(intervals []Interval, base int64, rules []RateRule, minMinutes, roundingMinutes int) int64 {
	var played int64
	for _, iv := range intervals {
		if iv.To.After(iv.From) {
			played += int64(iv.To.Sub(iv.From) / time.Second)
		}
	}
	if played <= 0 {
		return 0
	}
	minutes := (played + 59) / 60
	billed := minutes
	if billed < int64(minMinutes) {
		billed = int64(minMinutes)
	}
	if roundingMinutes > 1 {
		r := int64(roundingMinutes)
		billed = (billed + r - 1) / r * r
	}

	var sum, last int64
	var counted int64
	for _, iv := range intervals {
		for t := iv.From; t.Before(iv.To) && counted < minutes; t = t.Add(time.Minute) {
			last, _ = PriceAt(t, base, rules)
			sum += last
			counted++
		}
	}
	// Sisa menit dari potongan detik di beberapa interval (mis. 30 detik +
	// 40 detik = 2 menit tagih, tapi baru 1 langkah terhitung).
	for ; counted < minutes; counted++ {
		sum += last
	}
	sum += (billed - minutes) * last
	return CeilTo((sum+59)/60, 100)
}

// TimedMinutesAmount: harga durasi bebas mulai [from] selama [minutes]
// menit (paket custom & tambah waktu per menit).
func TimedMinutesAmount(from time.Time, minutes int, base int64, rules []RateRule) int64 {
	return TimedRentalAmount([]Interval{{From: from, To: from.Add(time.Duration(minutes) * time.Minute)}}, base, rules, 0, 1)
}
