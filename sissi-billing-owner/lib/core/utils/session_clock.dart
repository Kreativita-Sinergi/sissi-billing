import 'package:sissi_billing_owner/core/models/models.dart';

// Jam server. Jam HP bisa saja melenceng; semua hitung mundur memakai selisih
// terhadap `server_time` yang dikirim bersama data stasiun.
Duration _offset = Duration.zero;

void syncServerClock(DateTime serverTime) =>
    _offset = serverTime.difference(DateTime.now());

DateTime serverNow() => DateTime.now().add(_offset);

/// Perhitungan langsung dari potret sesi terakhir (padanan `lib/clock.ts`).
extension LiveSession on PlaySession {
  bool get isPackage => billingMode == 'package';

  int _elapsed(DateTime? now) {
    if (status != 'running') return 0;
    final s = (now ?? serverNow()).difference(serverTime).inSeconds;
    return s < 0 ? 0 : s;
  }

  int livePlayed([DateTime? now]) => playedSeconds + _elapsed(now);

  int? liveRemaining([DateTime? now]) {
    final r = remainingSeconds;
    if (r == null) return null;
    final left = r - _elapsed(now);
    return left < 0 ? 0 : left;
  }

  /// 0..1 — porsi waktu paket yang sudah terpakai.
  double progress([DateTime? now]) => !isPackage || bookedMinutes == 0
      ? 0
      : (livePlayed(now) / (bookedMinutes * 60)).clamp(0, 1).toDouble();

  int _billedMinutes(int played) {
    if (played <= 0) return 0;
    var m = (played / 60).ceil();
    if (m < minMinutes) m = minMinutes;
    if (roundingMinutes > 1) {
      m = (m / roundingMinutes).ceil() * roundingMinutes;
    }
    return m;
  }

  /// Perkiraan tagihan sewa argo saat ini; server tetap yang menghitung angka
  /// finalnya.
  int liveRental([DateTime? now]) {
    if (isPackage || status != 'running') return rentalAmount;
    final extra =
        _billedMinutes(livePlayed(now)) - _billedMinutes(playedSeconds);
    if (extra <= 0) return rentalAmount;
    final price = currentPricePerHour > 0 ? currentPricePerHour : pricePerHour;
    final raw = (price * extra / 60).ceil();
    return rentalAmount + (raw / 100).ceil() * 100;
  }

  int liveTotal([DateTime? now]) => liveRental(now) + fnbAmount;

  /// Tagihan yang belum dibayar: seluruh tagihan untuk sesi biasa, sisa
  /// kekurangan dari server untuk sesi bayar di muka.
  int liveDue([DateTime? now]) => prepaid ? amountDue ?? 0 : liveTotal(now);
}
