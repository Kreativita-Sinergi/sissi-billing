import 'package:flutter/material.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/device/models/session_clock.dart';

/// Angka-angka sesi berjalan untuk timer mini & panel, dihitung per detik.
class SessionFigures {
  factory SessionFigures.of(PcViewState view, DateTime now) {
    final clock = view.sessionClock;
    if (clock == null) return const SessionFigures._empty();
    final session = clock.session;
    final remaining = clock.remainingSeconds(now);
    final warnAt = (view.device?.warnBeforeMinutes ?? 5) * 60;

    // Argo offline: PC terkunci setelah masa tenggang habis.
    int? offlineLockIn;
    if (!session.isPackage && view.link != LinkStatus.online) {
      final since = view.lastContactAt ?? view.receivedAt ?? now;
      final grace = Duration(
        minutes: (view.device?.pcOfflineGraceMinutes ?? 10).clamp(0, 240),
      );
      // Dibatasi 0…masa tenggang: kontak terakhir bisa tercatat sedikit
      // "setelah" detak jam UI (jam bergeser), jangan tampil melebihi tenggang.
      offlineLockIn = (grace.inSeconds - now.difference(since).inSeconds).clamp(
        0,
        grace.inSeconds,
      );
    }

    return SessionFigures._(
      clock: clock,
      isPackage: session.isPackage,
      timerSeconds: remaining ?? clock.playedSeconds(now),
      progress: clock.progress(now),
      rental: clock.estimatedRental(now),
      fnb: session.fnbAmount,
      total: clock.estimatedTotal(now),
      warning: remaining != null && remaining <= warnAt,
      critical: remaining != null && remaining <= 60,
      offlineLockIn: offlineLockIn,
    );
  }

  const SessionFigures._({
    required this.clock,
    required this.isPackage,
    required this.timerSeconds,
    required this.progress,
    required this.rental,
    required this.fnb,
    required this.total,
    required this.warning,
    required this.critical,
    required this.offlineLockIn,
  });

  const SessionFigures._empty()
    : clock = null,
      isPackage = false,
      timerSeconds = 0,
      progress = null,
      rental = 0,
      fnb = 0,
      total = 0,
      warning = false,
      critical = false,
      offlineLockIn = null;

  final SessionClock? clock;
  final bool isPackage;

  /// Sisa waktu (paket) atau durasi main (argo).
  final int timerSeconds;
  final double? progress;
  final int rental;
  final int fnb;
  final int total;
  final bool warning;
  final bool critical;

  /// Detik sampai PC argo terkunci karena offline; null = tersambung.
  final int? offlineLockIn;

  String get timerText => formatHms(timerSeconds);
  String get timerLabel => isPackage ? 'Sisa waktu' : 'Durasi main';

  Color get accent => critical
      ? AppColors.ended
      : warning
      ? AppColors.orange
      : AppColors.running;
}
