package service

import (
	"context"
	"time"
)

// StartScheduler memeriksa timer sesi setiap 2 detik dan booking yang
// tidak datang setiap menit, sampai ctx berakhir.
func StartScheduler(ctx context.Context, sessions SessionService, bookings BookingService) {
	go func() {
		ticker := time.NewTicker(2 * time.Second)
		defer ticker.Stop()
		tick := 0
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				sessions.ProcessTimers(ctx)
				// Booking cukup diperiksa tiap menit.
				if tick++; tick%30 == 0 {
					bookings.ExpireNoShows(ctx)
				}
			}
		}
	}()
}
