package helper

import (
	"testing"
	"time"
)

func TestLoginLimiter(t *testing.T) {
	l := NewLoginLimiter(3, time.Minute)
	for i := 0; i < 3; i++ {
		if _, blocked := l.Blocked("1.1.1.1", "admin"); blocked {
			t.Fatalf("diblokir terlalu cepat pada percobaan %d", i)
		}
		l.Fail("1.1.1.1", "Admin")
	}
	if _, blocked := l.Blocked("1.1.1.1", "admin"); !blocked {
		t.Fatal("seharusnya diblokir setelah 3 kali salah")
	}
	if _, blocked := l.Blocked("2.2.2.2", "admin"); blocked {
		t.Fatal("IP lain tidak boleh ikut diblokir")
	}
	l.Reset("1.1.1.1", "admin")
	if _, blocked := l.Blocked("1.1.1.1", "admin"); blocked {
		t.Fatal("reset harus membuka blokir")
	}
}
