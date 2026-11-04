import 'dart:math' as math;

import 'package:sissi_billing_pc/features/device/models/device_state.dart';

/// Jam server yang dikoreksi untuk PC.
///
/// Jam PC tidak dipercaya mentah-mentah: pada setiap `state` dicatat
/// `serverTime` dan `DateTime.now()` lokal saat diterima, lalu
/// `offset = serverTime − localNow`. "Sekarang menurut server" =
/// `localNow + offset`.
class ServerClock {
  const ServerClock({
    required this.serverTime,
    required this.receivedAt,
    this.utcOffsetMinutes,
  });

  /// `server_time` pada potret terakhir.
  final DateTime serverTime;

  /// `DateTime.now()` lokal saat potret itu diterima.
  final DateTime receivedAt;

  /// Zona waktu server; null → pakai zona waktu PC.
  final int? utcOffsetMinutes;

  Duration get offset => serverTime.difference(receivedAt);

  /// Instan sekarang menurut server.
  DateTime serverNow(DateTime localNow) => localNow.add(offset);

  /// Detik yang berlalu sejak potret (≥ 0).
  int elapsedSeconds(DateTime localNow) {
    final s = serverNow(localNow).difference(serverTime).inSeconds;
    return s < 0 ? 0 : s;
  }

  /// Instan [t] sebagai jam dinding di zona server (untuk ditampilkan).
  DateTime wall(DateTime t) {
    final offset = utcOffsetMinutes;
    if (offset == null) return t.toLocal();
    final w = t.toUtc().add(Duration(minutes: offset));
    // Bangun ulang sebagai waktu "lokal" tanpa konversi zona.
    return DateTime(w.year, w.month, w.day, w.hour, w.minute, w.second);
  }

  /// Jam dinding server sekarang.
  DateTime wallNow(DateTime localNow) => wall(serverNow(localNow));
}

/// Hitungan waktu sesi yang hidup tiap detik dari satu potret server.
class SessionClock {
  const SessionClock({required this.session, required this.receivedAt});

  final Session session;

  /// `DateTime.now()` lokal saat potret sesi diterima.
  final DateTime receivedAt;

  ServerClock get _clock =>
      ServerClock(serverTime: session.serverTime, receivedAt: receivedAt);

  bool get isRunning => session.status == StationStatus.running;
  bool get isPaused => session.status == StationStatus.paused;
  bool get isEnded => session.status == StationStatus.ended;

  /// Detik berjalan sejak potret; 0 bila dijeda/selesai (waktu dibekukan).
  int elapsedSeconds(DateTime localNow) =>
      isRunning ? _clock.elapsedSeconds(localNow) : 0;

  /// `played = played_seconds + (now + offset − serverTime)` saat berjalan.
  int playedSeconds(DateTime localNow) =>
      session.playedSeconds + elapsedSeconds(localNow);

  /// Sisa waktu paket (≥ 0), null untuk mode argo.
  int? remainingSeconds(DateTime localNow) {
    final remaining = session.remainingSeconds;
    if (remaining == null) {
      if (!session.isPackage) return null;
      return math.max(0, session.bookedMinutes * 60 - playedSeconds(localNow));
    }
    return math.max(0, remaining - elapsedSeconds(localNow));
  }

  /// Sisa / total paket (0..1), null untuk argo.
  double? progress(DateTime localNow) {
    final remaining = remainingSeconds(localNow);
    final total = session.bookedMinutes * 60;
    if (remaining == null || total <= 0) return null;
    return (remaining / total).clamp(0.0, 1.0);
  }

  /// Perkiraan biaya sewa sekarang.
  ///
  /// Paket: harga paket dari server. Argo: angka server pada potret terakhir
  /// ditambah menit tagih sejak itu dengan harga yang berlaku sekarang
  /// (happy hour / tarif malam ikut terhitung), dibulatkan ke Rp100.
  int estimatedRental(DateTime localNow) {
    if (session.isPackage || !isRunning) return session.rentalAmount;
    final extra =
        billedMinutes(playedSeconds(localNow)) -
        billedMinutes(session.playedSeconds);
    if (extra <= 0) return session.rentalAmount;
    final price = session.currentPricePerHour > 0
        ? session.currentPricePerHour
        : session.pricePerHour;
    return session.rentalAmount + ceilTo((price * extra + 59) ~/ 60, 100);
  }

  /// Menit yang ditagih untuk [seconds] main (minimum & pembulatan blok).
  int billedMinutes(int seconds) {
    if (seconds <= 0) return 0;
    final minutes = math.max((seconds + 59) ~/ 60, session.minMinutes);
    final r = session.roundingMinutes;
    return r > 1 ? (minutes + r - 1) ~/ r * r : minutes;
  }

  int estimatedTotal(DateTime localNow) =>
      estimatedRental(localNow) + session.fnbAmount;
}

/// Sama dengan `helper.RentalAmount` di server.
int estimateOpenRental(
  int playedSeconds,
  int pricePerHour, {
  int minMinutes = 0,
  int roundingMinutes = 1,
}) {
  if (playedSeconds <= 0) return 0;
  var minutes = (playedSeconds + 59) ~/ 60;
  if (minutes < minMinutes) minutes = minMinutes;
  if (roundingMinutes > 1) {
    minutes =
        (minutes + roundingMinutes - 1) ~/ roundingMinutes * roundingMinutes;
  }
  final amount = (pricePerHour * minutes + 59) ~/ 60;
  return ceilTo(amount, 100);
}

int ceilTo(int value, int step) {
  if (step <= 1 || value % step == 0) return value;
  return (value ~/ step + 1) * step;
}
