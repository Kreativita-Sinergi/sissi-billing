import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/tv_control/controllers/tv_control_controller.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

part 'play_controller.g.dart';

/// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
/// mulai, atau lewat tombol "Mulai Main".
@Riverpod(keepAlive: true)
class PlayController extends _$PlayController {
  @override
  void build() {}

  /// Kembalikan layar ke billing (sesi dihentikan / waktu habis).
  Future<void> returnToApp() async {
    final tv = ref.read(tvControlControllerProvider.notifier);
    if (tv.isExternal) unawaited(tv.show(TvCommand.billing));
    await ref.read(tvNativeProvider).bringToFront();
  }

  Future<void> openConsole() async {
    final tv = ref.read(tvControlControllerProvider.notifier);
    if (tv.isExternal) return tv.show(TvCommand.ps);
    if (ref.read(tvControlControllerProvider).mode == TvMode.manual) {
      ref
          .read(alertsControllerProvider.notifier)
          .toast('Pindah ke PlayStation dengan remote TV (Input/Source).');
      return;
    }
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
