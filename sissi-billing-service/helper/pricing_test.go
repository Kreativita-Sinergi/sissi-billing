package helper

import "testing"

func TestRentalAmount(t *testing.T) {
	cases := []struct {
		name     string
		seconds  int64
		price    int64
		min, rnd int
		want     int64
	}{
		{"nol", 0, 10000, 0, 1, 0},
		{"satu jam pas", 3600, 10000, 0, 1, 10000},
		{"61 detik jadi 2 menit", 61, 6000, 0, 1, 200},
		{"minimal 30 menit", 600, 12000, 30, 1, 6000},
		{"pembulatan 15 menit", 16 * 60, 10000, 0, 15, 5000},
		{"rupiah dibulatkan ke 100", 7 * 60, 10000, 0, 1, 1200},
	}
	for _, c := range cases {
		if got := RentalAmount(c.seconds, c.price, c.min, c.rnd); got != c.want {
			t.Errorf("%s: got %d want %d", c.name, got, c.want)
		}
	}
}
