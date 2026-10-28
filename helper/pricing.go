package helper

// RentalAmount menghitung tagihan sewa sesi argo.
//
//   - menit dihitung naik (main 61 detik = 2 menit);
//   - di bawah minMinutes ditagih minMinutes;
//   - dibulatkan naik ke kelipatan roundingMinutes (mis. per 15 menit);
//   - hasil rupiah dibulatkan naik ke kelipatan Rp100.
func RentalAmount(playedSeconds int64, pricePerHour int64, minMinutes, roundingMinutes int) int64 {
	if playedSeconds <= 0 {
		return 0
	}
	minutes := (playedSeconds + 59) / 60
	if minutes < int64(minMinutes) {
		minutes = int64(minMinutes)
	}
	if roundingMinutes > 1 {
		r := int64(roundingMinutes)
		minutes = (minutes + r - 1) / r * r
	}
	amount := (pricePerHour*minutes + 59) / 60
	return CeilTo(amount, 100)
}

// ExtraMinutesAmount: harga tambahan waktu custom (bukan paket) pada sesi
// paket, mengikuti tarif per jam stasiun.
func ExtraMinutesAmount(minutes int, pricePerHour int64) int64 {
	return CeilTo((pricePerHour*int64(minutes)+59)/60, 100)
}

func CeilTo(value, step int64) int64 {
	if step <= 1 || value%step == 0 {
		return value
	}
	return (value/step + 1) * step
}
