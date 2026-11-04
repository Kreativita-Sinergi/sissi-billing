import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/lock_policy.dart';

final t0 = DateTime.utc(2026, 11, 4, 12);

Session _session({
  String mode = BillingMode.package,
  String status = StationStatus.running,
  int? remaining = 600,
  int booked = 60,
}) => Session(
  id: 's1',
  billingMode: mode,
  status: status,
  bookedMinutes: booked,
  remainingSeconds: mode == BillingMode.package ? remaining : null,
  startedAt: t0.subtract(const Duration(minutes: 50)),
  serverTime: t0,
);

DeviceState _state({Session? session, String status = StationStatus.idle}) =>
    DeviceState(
      paired: true,
      station: Station(
        id: 'st1',
        name: 'PC-01',
        status: session?.status ?? status,
        session: session,
      ),
      serverTime: t0,
    );

LockDecision _decide(
  DeviceState? state, {
  Duration after = Duration.zero,
  bool online = true,
  DateTime? lastContactAt,
  bool manualLock = false,
  bool maintenanceUnlock = false,
}) => decideLock(
  state: state,
  snapshotAt: t0,
  now: t0.add(after),
  online: online,
  lastContactAt: lastContactAt ?? t0,
  manualLock: manualLock,
  maintenanceUnlock: maintenanceUnlock,
);

void main() {
  test('belum dipasangkan → layar pairing', () {
    expect(_decide(null).screen, PcScreen.pairing);
    final unpaired = DeviceState(serverTime: t0, pairCode: '123456');
    expect(_decide(unpaired).reason, LockReason.pairing);
  });

  test('stasiun kosong terkunci; perawatan punya alasan sendiri', () {
    expect(
      _decide(_state()),
      const LockDecision(PcScreen.locked, LockReason.idle),
    );
    expect(
      _decide(_state(status: StationStatus.maintenance)).reason,
      LockReason.maintenance,
    );
  });

  test('"Buka untuk perawatan" membuka stasiun kosong, kalah oleh Kunci', () {
    expect(_decide(_state(), maintenanceUnlock: true).locked, isFalse);
    expect(
      _decide(_state(), maintenanceUnlock: true, manualLock: true).locked,
      isTrue,
    );
  });

  test('paket berjalan terbuka lalu terkunci tepat saat sisa habis', () {
    final s = _state(session: _session());
    expect(_decide(s, after: const Duration(seconds: 599)).locked, isFalse);
    expect(
      _decide(s, after: const Duration(seconds: 600)),
      const LockDecision(PcScreen.locked, LockReason.timeUp),
    );
  });

  test('paket tetap dihitung mundur walau offline', () {
    final s = _state(session: _session());
    expect(
      _decide(s, online: false, after: const Duration(minutes: 5)).locked,
      isFalse,
    );
    expect(
      _decide(s, online: false, after: const Duration(minutes: 11)).reason,
      LockReason.timeUp,
    );
  });

  test('dijeda, selesai, dan dikunci kasir → terkunci', () {
    expect(
      _decide(_state(session: _session(status: StationStatus.paused))).reason,
      LockReason.paused,
    );
    expect(
      _decide(_state(session: _session(status: StationStatus.ended))).reason,
      LockReason.timeUp,
    );
    expect(
      _decide(_state(session: _session()), manualLock: true).reason,
      LockReason.kasirLock,
    );
  });

  test('argo offline terbuka selama masa tenggang, lalu terkunci', () {
    final s = _state(session: _session(mode: BillingMode.open));
    expect(
      _decide(s, after: const Duration(hours: 3)).locked,
      isFalse,
      reason: 'online: argo tidak pernah terkunci sendiri',
    );
    expect(
      _decide(s, online: false, after: const Duration(minutes: 9)).locked,
      isFalse,
    );
    expect(
      _decide(s, online: false, after: const Duration(minutes: 10)).reason,
      LockReason.offlineGraceOver,
    );
  });

  test('masa tenggang dihitung dari kontak terakhir, bukan potret', () {
    final s = _state(session: _session(mode: BillingMode.open));
    final decision = _decide(
      s,
      online: false,
      after: const Duration(minutes: 12),
      lastContactAt: t0.add(const Duration(minutes: 5)),
    );
    expect(decision.locked, isFalse);
  });
}
