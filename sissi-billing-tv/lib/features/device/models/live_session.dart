import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';

/// Nilai sesi yang dihitung untuk satu detik tertentu — diturunkan dari potret
/// server, tidak pernah dari jam TV saja.
class LiveSession {
  const LiveSession({
    required this.session,
    required this.status,
    required this.playedSeconds,
    required this.remainingSeconds,
    required this.progress,
    required this.rentalAmount,
    required this.totalAmount,
    required this.warnSeconds,
    required this.startedWall,
    required this.endsWall,
  });

  final Session session;

  /// Status stasiun (`running` / `paused` / `ended`).
  final String status;
  final int playedSeconds;
  final int? remainingSeconds;
  final double? progress;
  final int rentalAmount;
  final int totalAmount;
  final int warnSeconds;
  final DateTime startedWall;

  /// Jam selesai; null saat argo atau dijeda.
  final DateTime? endsWall;

  bool get isPackage => session.isPackage;
  bool get isRunning => status == StationStatus.running;
  bool get isPaused => status == StationStatus.paused;
  bool get isEnded => status == StationStatus.ended;

  /// Sisa waktu paket sudah di bawah batas peringatan.
  bool get isWarning {
    final r = remainingSeconds;
    return isPackage && !isEnded && r != null && r > 0 && r <= warnSeconds;
  }

  /// Menit sisa dibulatkan ke atas (untuk "Sisa waktu X menit").
  int get minutesLeft => ((remainingSeconds ?? 0) + 59) ~/ 60;

  static LiveSession? from(DeviceViewState view, DateTime now) {
    final station = view.station;
    final sessionClock = view.sessionClock;
    final clock = view.clock;
    if (station == null || sessionClock == null || clock == null) return null;
    final session = sessionClock.session;

    // Status stasiun lebih berwenang; status sesi sebagai cadangan.
    final status = switch (station.status) {
      StationStatus.running ||
      StationStatus.paused ||
      StationStatus.ended => station.status,
      _ => session.status,
    };

    final remaining = sessionClock.remainingSeconds(now);
    // Selama jeda, jam selesai dari server belum bergeser (baru dihitung ulang
    // saat dilanjutkan), jadi jangan ditampilkan.
    var endsAt = status == StationStatus.paused ? null : session.endsAt;
    if (endsAt == null &&
        remaining != null &&
        status == StationStatus.running) {
      endsAt = clock.serverNow(now).add(Duration(seconds: remaining));
    }

    return LiveSession(
      session: session,
      status: status,
      playedSeconds: sessionClock.playedSeconds(now),
      remainingSeconds: remaining,
      progress: sessionClock.progress(now),
      rentalAmount: sessionClock.estimatedRental(now),
      totalAmount: sessionClock.estimatedTotal(now),
      warnSeconds: (view.device?.warnBeforeMinutes ?? 5) * 60,
      startedWall: clock.wall(session.startedAt),
      endsWall: endsAt == null ? null : clock.wall(endsAt),
    );
  }
}
