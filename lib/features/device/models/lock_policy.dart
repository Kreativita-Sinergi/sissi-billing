import 'package:flutter/foundation.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/session_clock.dart';

/// Apa yang tampil di PC sekarang.
enum PcScreen {
  /// Belum dipasangkan: kode pairing di layar kunci.
  pairing,

  /// Stasiun kosong / perawatan / waktu habis / dikunci kasir: layar kunci.
  locked,

  /// Sesi berjalan: desktop terbuka, jendela timer kecil di pojok.
  unlocked,
}

/// Alasan layar kunci (untuk teks di layar).
enum LockReason {
  idle,
  maintenance,
  paused,
  timeUp,
  kasirLock,
  offlineGraceOver,
  pairing,
  none,
}

@immutable
class LockDecision {
  const LockDecision(this.screen, this.reason);
  final PcScreen screen;
  final LockReason reason;

  bool get locked => screen != PcScreen.unlocked;

  // Dievaluasi tiap detik; kesamaan nilai mencegah rebuild & ubah jendela.
  @override
  bool operator ==(Object other) =>
      other is LockDecision && other.screen == screen && other.reason == reason;

  @override
  int get hashCode => Object.hash(screen, reason);
}

/// Memutuskan PC terkunci atau terbuka dari potret server terakhir.
///
/// Server tetap satu-satunya sumber kebenaran; aturan ini hanya menjaga PC
/// saat koneksi putus (poin "offline"):
///
/// * Paket: terkunci tepat saat sisa waktu menurut jam lokal ber-offset habis,
///   tersambung atau tidak.
/// * Argo: selama offline tetap terbuka paling lama `pcOfflineGraceMinutes` sejak
///   kontak terakhir dengan server, lalu terkunci sampai tersambung lagi.
/// * Dijeda kasir: terkunci (waktu tidak dihitung).
/// * manualLock (perintah "Kunci" dari kasir) menang atas segalanya, kecuali
///   maintenanceUnlock (perintah "Buka untuk perawatan") pada stasiun tanpa sesi.
LockDecision decideLock({
  required DeviceState? state,
  required DateTime snapshotAt,
  required DateTime now,
  required bool online,
  required DateTime? lastContactAt,
  bool manualLock = false,
  bool maintenanceUnlock = false,
}) {
  if (state == null || !state.paired || state.station == null) {
    return const LockDecision(PcScreen.pairing, LockReason.pairing);
  }
  final station = state.station!;
  final session = station.session;

  if (session == null) {
    if (maintenanceUnlock && !manualLock) {
      return const LockDecision(PcScreen.unlocked, LockReason.none);
    }
    return LockDecision(
      PcScreen.locked,
      station.status == StationStatus.maintenance
          ? LockReason.maintenance
          : LockReason.idle,
    );
  }
  if (manualLock) {
    return const LockDecision(PcScreen.locked, LockReason.kasirLock);
  }

  switch (session.status) {
    case StationStatus.ended:
      return const LockDecision(PcScreen.locked, LockReason.timeUp);
    case StationStatus.paused:
      return const LockDecision(PcScreen.locked, LockReason.paused);
  }

  final clock = SessionClock(session: session, receivedAt: snapshotAt);
  if (session.isPackage) {
    final remaining = clock.remainingSeconds(now) ?? 0;
    if (remaining <= 0) {
      return const LockDecision(PcScreen.locked, LockReason.timeUp);
    }
    return const LockDecision(PcScreen.unlocked, LockReason.none);
  }

  // Argo: tanpa batas waktu dari server, jadi offline dibatasi masa tenggang.
  if (!online) {
    final since = lastContactAt ?? snapshotAt;
    final grace = Duration(minutes: state.pcOfflineGraceMinutes.clamp(0, 240));
    if (now.difference(since) >= grace) {
      return const LockDecision(PcScreen.locked, LockReason.offlineGraceOver);
    }
  }
  return const LockDecision(PcScreen.unlocked, LockReason.none);
}

/// Teks layar kunci per alasan.
String lockTitle(LockReason r) => switch (r) {
  LockReason.idle => 'PC siap dipakai',
  LockReason.maintenance => 'Sedang perawatan',
  LockReason.paused => 'Waktu dijeda',
  LockReason.timeUp => 'Waktu habis',
  LockReason.kasirLock => 'Dikunci kasir',
  LockReason.offlineGraceOver => 'Menghubungkan ke server…',
  LockReason.pairing => 'Pasangkan PC ini',
  LockReason.none => '',
};
