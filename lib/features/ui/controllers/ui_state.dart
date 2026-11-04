import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_pc/core/platform/pc_window.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/lock_policy.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';

part 'ui_state.g.dart';

/// Detak 1 detik untuk hitung mundur, jam, dan aturan kunci offline.
@Riverpod(keepAlive: true)
Stream<DateTime> ticker(Ref ref) =>
    Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());

/// Waktu lokal sekarang (ikut [ticker]).
@riverpod
DateTime now(Ref ref) => ref.watch(tickerProvider).value ?? DateTime.now();

/// Kunci atau buka, dihitung ulang tiap detik dari potret server terakhir.
@riverpod
LockDecision lockDecision(Ref ref) {
  final view = ref.watch(pcControllerProvider);
  final now = ref.watch(nowProvider);
  return decideLock(
    state: view.device,
    snapshotAt: view.receivedAt ?? now,
    now: now,
    online: view.link == LinkStatus.online,
    lastContactAt: view.lastContactAt,
    manualLock: view.manualLock,
    maintenanceUnlock: view.maintenanceUnlock,
  );
}

/// Pesan yang masih berlaku (belum lewat `until`).
@riverpod
PcNotice? activeNotice(Ref ref) {
  final notice = ref.watch(pcControllerProvider).notice;
  if (notice == null) return null;
  return notice.until.isAfter(ref.watch(nowProvider)) ? notice : null;
}

/// Panel lengkap terbuka (hanya saat sesi berjalan).
@Riverpod(keepAlive: true)
class PanelOpen extends _$PanelOpen {
  @override
  bool build() => false;

  void set({required bool open}) => state = open;
  void toggle() => state = !state;
}

/// Layar admin (setelah PIN benar) sedang terbuka.
@Riverpod(keepAlive: true)
class AdminOpen extends _$AdminOpen {
  @override
  bool build() => false;

  void set({required bool open}) => state = open;
}

/// Bentuk jendela yang seharusnya sekarang.
@riverpod
WindowMode windowMode(Ref ref) {
  if (ref.watch(adminOpenProvider)) return WindowMode.lock;
  final decision = ref.watch(lockDecisionProvider);
  if (decision.locked) return WindowMode.lock;
  if (ref.watch(panelOpenProvider)) return WindowMode.panel;
  return ref.watch(activeNoticeProvider) != null
      ? WindowMode.miniNotice
      : WindowMode.mini;
}
