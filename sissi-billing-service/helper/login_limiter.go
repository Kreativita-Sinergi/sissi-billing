package helper

import (
	"strings"
	"sync"
	"time"
)

// LoginLimiter menolak percobaan login setelah terlalu banyak salah dari
// alamat + username yang sama, untuk mencegah tebak-tebakan password dari
// jaringan rental (Wi-Fi pelanggan sering satu jaringan dengan PC kasir).
type LoginLimiter struct {
	mu       sync.Mutex
	failures map[string][]time.Time
	max      int
	window   time.Duration
}

func NewLoginLimiter(max int, window time.Duration) *LoginLimiter {
	return &LoginLimiter{failures: map[string][]time.Time{}, max: max, window: window}
}

func limiterKey(ip, username string) string {
	return ip + "|" + strings.ToLower(strings.TrimSpace(username))
}

func (l *LoginLimiter) recent(key string, now time.Time) []time.Time {
	kept := l.failures[key][:0]
	for _, t := range l.failures[key] {
		if now.Sub(t) < l.window {
			kept = append(kept, t)
		}
	}
	if len(kept) == 0 {
		delete(l.failures, key)
		return nil
	}
	l.failures[key] = kept
	return kept
}

// Blocked mengembalikan sisa waktu tunggu bila sedang diblokir.
func (l *LoginLimiter) Blocked(ip, username string) (time.Duration, bool) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	list := l.recent(limiterKey(ip, username), now)
	if len(list) < l.max {
		return 0, false
	}
	return l.window - now.Sub(list[0]), true
}

func (l *LoginLimiter) Fail(ip, username string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	key := limiterKey(ip, username)
	l.failures[key] = append(l.recent(key, time.Now()), time.Now())
}

func (l *LoginLimiter) Reset(ip, username string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	delete(l.failures, limiterKey(ip, username))
}
