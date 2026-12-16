import 'package:sissi_billing_tv/features/device/models/live_session.dart';

/// Perpindahan layar TV yang harus dilakukan setelah sesi berubah.
enum ConsoleSwitch { none, openConsole, returnToApp }

/// Menentukan kapan TV pindah sendiri ke HDMI PlayStation dan kapan kembali ke
/// Sissi. Hanya bereaksi pada perubahan sesi, supaya pemain yang sengaja
/// kembali ke Sissi (mis. memesan makanan) tidak dilempar lagi ke game.
class ConsoleSwitcher {
  String? _sessionId;
  bool _running = false;
  bool _paused = false;

  ConsoleSwitch update(LiveSession? live, {required bool foreground}) {
    final previousId = _sessionId;
    final wasRunning = _running;
    final wasPaused = _paused;

    final remaining = live?.remainingSeconds;
    final expired =
        live != null && live.isPackage && remaining != null && remaining <= 0;
    _sessionId = live?.session.id;
    _running = live != null && live.isRunning && !expired;
    _paused = live != null && live.isPaused;

    if (live == null) {
      // Sesi dihentikan / dipindah kasir. Waktu paket habis ditangani
      // `AlertsController.timeUp`.
      return previousId != null && !foreground
          ? ConsoleSwitch.returnToApp
          : ConsoleSwitch.none;
    }
    if (!_running) return ConsoleSwitch.none;
    if (previousId != _sessionId) return ConsoleSwitch.openConsole;
    if (wasRunning) return ConsoleSwitch.none;
    // Lanjut dari jeda: game biasanya masih di depan, tak perlu dibuka ulang.
    if (wasPaused && !foreground) return ConsoleSwitch.none;
    return ConsoleSwitch.openConsole;
  }
}
