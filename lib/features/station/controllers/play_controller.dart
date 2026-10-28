import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';

part 'play_controller.g.dart';

/// Aksi "Mulai Main": pindah ke input HDMI tempat PlayStation tersambung.
@Riverpod(keepAlive: true)
class PlayController extends _$PlayController {
  @override
  void build() {}

  Future<void> openConsole() async {
    final ok = await ref.read(tvNativeProvider).openHdmi();
    if (!ok) {
      ref
          .read(alertsControllerProvider.notifier)
          .toast('Pindah ke HDMI lewat remote TV (tombol Input/Source).');
    }
  }
}
