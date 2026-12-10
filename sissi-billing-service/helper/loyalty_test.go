package helper

import "testing"

func TestSlugify(t *testing.T) {
	cases := []struct {
		in   string
		want string
	}{
		{"Loka Game Center", "loka-game-center"},
		{"  PS5 Arena & Cafe!!  ", "ps5-arena-cafe"},
		{"***", "rental"},
		{"Rental   01 --- Bandung", "rental-01-bandung"},
	}
	for _, tc := range cases {
		if got := Slugify(tc.in); got != tc.want {
			t.Errorf("Slugify(%q) = %q, want %q", tc.in, got, tc.want)
		}
	}
}

func TestCalculateEarnedPoints(t *testing.T) {
	if got := CalculateEarnedPoints(25000, 10000); got != 2 {
		t.Fatalf("expected 2 points, got %d", got)
	}
	if got := CalculateEarnedPoints(9999, 10000); got != 0 {
		t.Fatalf("expected 0 points, got %d", got)
	}
	if got := CalculateEarnedPoints(50000, 0); got != 0 {
		t.Fatalf("expected 0 when earnPerRp=0, got %d", got)
	}
	if got := CalculateEarnedPoints(-5000, 10000); got != 0 {
		t.Fatalf("expected 0 for negative total, got %d", got)
	}
}

func TestCalculatePointRedemption(t *testing.T) {
	pts, disc := CalculatePointRedemption(10, 20, 500, 15000)
	if pts != 10 || disc != 5000 {
		t.Fatalf("got (%d, %d), want (10, 5000)", pts, disc)
	}

	// Cap to available points
	pts, disc = CalculatePointRedemption(30, 12, 500, 50000)
	if pts != 12 || disc != 6000 {
		t.Fatalf("got (%d, %d), want (12, 6000)", pts, disc)
	}

	// Cap to max discount (bill remainder)
	pts, disc = CalculatePointRedemption(50, 50, 500, 3200)
	if pts != 7 || disc != 3200 {
		t.Fatalf("got (%d, %d), want (7, 3200)", pts, disc)
	}

	// Invalid / zero inputs
	pts, disc = CalculatePointRedemption(0, 10, 500, 10000)
	if pts != 0 || disc != 0 {
		t.Fatalf("expected (0, 0), got (%d, %d)", pts, disc)
	}
}
