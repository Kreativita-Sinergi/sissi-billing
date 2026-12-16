import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';

part 'play_controller.g.dart';

/// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
/// mulai, atau lewat tombol "Mulai Main".
@Riverpod(keepAlive: true)
class PlayController extends _$PlayController {
  @override
  void build() {}

  Future<void> openConsole() async {
    final inputId = ref.read(deviceControllerProvider).device?.hdmiInputId;
    final ok = await ref
        .read(tvNativeProvider)
        .openHdmi(inputId: inputId == null || inputId.isEmpty ? null : inputId);
    if (!ok) {
      ref
          .read(alertsControllerProvider.notifier)
          .toast('Pindah ke HDMI lewat remote TV (tombol Input/Source).');
    }
  }
}
