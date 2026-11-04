import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/platform/pc_native.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/device/models/ws_event.dart';

/// Penanganan pesan WebSocket & perintah kasir untuk PcController.
mixin PcEvents {
  PcViewState get view;
  set view(PcViewState value);
  PcNative get native;
  bool isCurrent(int gen);
  void apply(DeviceState device);
  Future<void> refresh(int gen);
  Future<void> reRegister();

  Future<void> _poll(int gen) async {
    try {
      await refresh(gen);
    } on Object {
      // Sambung ulang / polling berikutnya yang mencoba lagi.
    }
  }

  void notice(
    String title, {
    String body = '',
    bool urgent = false,
    Duration? duration,
  }) {
    view = view.copyWith(
      notice: PcNotice(
        title: title,
        body: body,
        urgent: urgent,
        until: DateTime.now().add(duration ?? AppConfig.messageDuration),
      ),
    );
  }

  void clearNotice() => view = view.copyWith(notice: null);

  Future<void> onEvent(int gen, WsEvent event) async {
    if (!isCurrent(gen)) return;
    view = view.copyWith(lastContactAt: DateTime.now());
    switch (event) {
      case StateEvent(:final state):
        apply(state);
      case WarningEvent(:final minutesLeft):
        notice(
          'Sisa waktu $minutesLeft menit',
          body: 'Simpan pekerjaanmu, atau minta tambah waktu ke kasir.',
          urgent: true,
        );
      case TimeUpEvent():
        notice(
          'Waktu habis',
          body: 'Silakan ke kasir untuk membayar.',
          urgent: true,
        );
      case IdentifyEvent(:final name):
        final fallback = view.station?.name ?? view.device?.deviceName ?? '';
        notice(
          name.isEmpty ? fallback : name,
          duration: AppConfig.identifyDuration,
        );
      case MessageEvent(:final text, :final from):
        notice(text, body: from.isEmpty ? '' : 'dari $from');
      case CommandEvent(:final command):
        await runCommand(command);
      case UnpairedEvent(:final deleted):
        if (deleted) {
          await reRegister();
        } else {
          await _poll(gen);
        }
      case UnknownEvent():
        break;
    }
  }

  Future<void> runCommand(PcCommand command) async {
    switch (command) {
      case PcCommand.lock:
        view = view.copyWith(manualLock: true, maintenanceUnlock: false);
      case PcCommand.unlock:
        view = view.copyWith(manualLock: false, maintenanceUnlock: true);
      case PcCommand.restart:
      case PcCommand.shutdown:
      case PcCommand.logoff:
        notice(
          switch (command) {
            PcCommand.logoff => 'Akun Windows akan keluar',
            PcCommand.restart => 'PC akan dinyalakan ulang',
            _ => 'PC akan dimatikan',
          },
          body: 'Perintah dari kasir.',
          urgent: true,
        );
        await native.system(command.name);
      case PcCommand.unknown:
        break;
    }
  }
}
