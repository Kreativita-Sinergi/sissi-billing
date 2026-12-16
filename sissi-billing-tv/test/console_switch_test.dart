import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';
import 'package:sissi_billing_tv/features/station/models/console_switch.dart';

LiveSession live({
  String id = 's1',
  String status = StationStatus.running,
  int? remaining = 3600,
}) {
  final at = DateTime.utc(2026, 12, 16, 9);
  return LiveSession(
    session: Session(
      id: id,
      billingMode: remaining == null ? BillingMode.open : BillingMode.package,
      status: status,
      startedAt: at,
      serverTime: at,
    ),
    status: status,
    playedSeconds: 0,
    remainingSeconds: remaining,
    progress: null,
    rentalAmount: 0,
    totalAmount: 0,
    warnSeconds: 300,
    startedWall: at,
    endsWall: null,
  );
}

void main() {
  test('opens the console once per session', () {
    final s = ConsoleSwitcher();
    expect(s.update(null, foreground: true), ConsoleSwitch.none);
    expect(s.update(live(), foreground: true), ConsoleSwitch.openConsole);
    // Pemain kembali ke Sissi untuk memesan: jangan dilempar lagi ke game.
    expect(s.update(live(), foreground: true), ConsoleSwitch.none);
    expect(
      s.update(live(id: 's2', remaining: null), foreground: false),
      ConsoleSwitch.openConsole,
    );
  });

  test('returns to the app when the cashier stops the session', () {
    final s = ConsoleSwitcher()
      ..update(live(remaining: null), foreground: true);
    expect(s.update(null, foreground: false), ConsoleSwitch.returnToApp);
    expect(s.update(null, foreground: false), ConsoleSwitch.none);
  });

  test('reopens the console after time is added to an ended session', () {
    final s = ConsoleSwitcher()..update(live(), foreground: true);
    expect(s.update(live(remaining: 0), foreground: false), ConsoleSwitch.none);
    expect(
      s.update(
        live(status: StationStatus.ended, remaining: 0),
        foreground: true,
      ),
      ConsoleSwitch.none,
    );
    expect(s.update(live(), foreground: true), ConsoleSwitch.openConsole);
  });

  test('resuming from pause only switches when Sissi is in front', () {
    for (final foreground in [true, false]) {
      final s = ConsoleSwitcher()
        ..update(live(), foreground: true)
        ..update(live(status: StationStatus.paused), foreground: foreground);
      expect(
        s.update(live(), foreground: foreground),
        foreground ? ConsoleSwitch.openConsole : ConsoleSwitch.none,
      );
    }
  });
}
