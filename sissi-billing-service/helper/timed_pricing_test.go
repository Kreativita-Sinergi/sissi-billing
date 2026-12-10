package helper

import (
	"testing"
	"time"
)

func at(day, hour, minute int) time.Time {
	// 2026-10-26 adalah Senin.
	return time.Date(2026, 10, 26+day, hour, minute, 0, 0, Location)
}

func TestRateRuleMatches(t *testing.T) {
	happy := RateRule{Days: []int{1, 2, 3, 4, 5}, StartMinute: 10 * 60, EndMinute: 15 * 60, PricePerHour: 5000}
	night := RateRule{Days: []int{5, 6}, StartMinute: 22 * 60, EndMinute: 2 * 60, PricePerHour: 15000}
	cases := []struct {
		rule RateRule
		t    time.Time
		want bool
	}{
		{happy, at(0, 10, 0), true},
		{happy, at(0, 15, 0), false},
		{happy, at(5, 11, 0), false}, // Sabtu
		{night, at(4, 23, 0), true},  // Jumat 23:00
		{night, at(5, 1, 30), true},  // Sabtu 01:30 = lanjutan Jumat malam
		{night, at(0, 1, 0), false},  // Senin 01:00 = lanjutan Minggu (tidak terdaftar)
		{night, at(6, 0, 30), true},  // Minggu 00:30 = lanjutan Sabtu malam
	}
	for i, c := range cases {
		if got := c.rule.Matches(c.t); got != c.want {
			t.Errorf("kasus %d: %v got %v want %v", i, c.t, got, c.want)
		}
	}
}

func TestTimedRentalAmountWithoutRulesEqualsFlat(t *testing.T) {
	for _, secs := range []int64{1, 61, 600, 3600, 5000, 7*3600 + 13} {
		from := at(0, 9, 0)
		got := TimedRentalAmount([]Interval{{from, from.Add(time.Duration(secs) * time.Second)}}, 8000, nil, 30, 5)
		if want := RentalAmount(secs, 8000, 30, 5); got != want {
			t.Errorf("%d detik: got %d want %d", secs, got, want)
		}
	}
}

func TestTimedRentalAmountCrossesHappyHour(t *testing.T) {
	happy := []RateRule{{Days: []int{1, 2, 3, 4, 5, 6, 7}, StartMinute: 10 * 60, EndMinute: 12 * 60, PricePerHour: 6000}}
	// 11:00–13:00 = 1 jam happy hour (Rp6.000) + 1 jam normal (Rp12.000).
	got := TimedRentalAmount([]Interval{{at(0, 11, 0), at(0, 13, 0)}}, 12000, happy, 0, 1)
	if got != 18000 {
		t.Fatalf("got %d want 18000", got)
	}
	// Jeda 11:30–12:30 tidak ditagih: 11:00–11:30 (3000) + 12:30–13:00 (6000).
	got = TimedRentalAmount([]Interval{{at(0, 11, 0), at(0, 11, 30)}, {at(0, 12, 30), at(0, 13, 0)}}, 12000, happy, 0, 1)
	if got != 9000 {
		t.Fatalf("dengan jeda got %d want 9000", got)
	}
	// Custom 90 menit mulai 11:30 → 30 mnt happy (3000) + 60 mnt normal (12000).
	if got := TimedMinutesAmount(at(0, 11, 30), 90, 12000, happy); got != 15000 {
		t.Fatalf("durasi bebas got %d want 15000", got)
	}
}

func TestPriceAtPrefersSpecificRule(t *testing.T) {
	rules := []RateRule{
		{Name: "Malam", Days: []int{1, 2, 3, 4, 5, 6, 7}, StartMinute: 18 * 60, EndMinute: 6 * 60, PricePerHour: 15000},
		{Name: "Promo Jam 8", Days: []int{1, 2, 3, 4, 5, 6, 7}, StartMinute: 20 * 60, EndMinute: 21 * 60, PricePerHour: 7000},
	}
	if p, name := PriceAt(at(0, 20, 30), 10000, rules); p != 7000 || name != "Promo Jam 8" {
		t.Fatalf("got %d %s", p, name)
	}
	if p, _ := PriceAt(at(0, 19, 0), 10000, rules); p != 15000 {
		t.Fatalf("got %d", p)
	}
	if p, name := PriceAt(at(0, 9, 0), 10000, rules); p != 10000 || name != "" {
		t.Fatalf("got %d %s", p, name)
	}
}
