import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/system/controllers/app_lifecycle_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

part 'system_controller.g.dart';

/// Efek sistem yang mengikuti status aplikasi:
/// - layar tetap menyala selama aplikasi di depan (wakelock);
/// - foreground service "Sissi Billing aktif" selama TV terpasang;
/// - tarik state saat aplikasi kembali ke depan.
@Riverpod(keepAlive: true)
void systemEffects(Ref ref) {
  final native = ref.read(tvNativeProvider);

  void applyWakelock(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      WakelockPlus.enable().ignore();
    }
  }

  applyWakelock(ref.read(appLifecycleControllerProvider));
  ref
    ..listen(appLifecycleControllerProvider, (prev, next) {
      applyWakelock(next);
      if (next == AppLifecycleState.resumed &&
          prev != AppLifecycleState.resumed) {
        ref.read(deviceControllerProvider.notifier).refresh();
      }
    })
    ..listen(
      deviceControllerProvider.select((s) => s.phase),
      (prev, next) {
        if (next == AppPhase.ready) {
          native.startKeepAlive();
        } else if (next == AppPhase.setup) {
          native.stopKeepAlive();
        }
      },
      fireImmediately: true,
    );
}

/// Prompt sekali-tampil izin "Tampilkan di atas aplikasi lain" setelah TV
/// terpasang. `true` = layar harus menampilkan dialog penjelasan.
@Riverpod(keepAlive: true)
class OverlayPrompt extends _$OverlayPrompt {
  @override
  bool build() {
    ref.listen(
      deviceControllerProvider.select((s) => s.phase),
      (_, phase) {
        if (phase == AppPhase.ready) _check();
      },
      fireImmediately: true,
    );
    return false;
  }

  Future<void> _check() async {
    final store = ref.read(localStoreProvider);
    if (store.overlayPrompted) return;
    // Dipanggil dari build() (fireImmediately): `state` baru boleh dibaca
    // setelah jeda async ini.
    final granted = await ref.read(tvNativeProvider).canDrawOverlays();
    if (!ref.mounted || granted || state || store.overlayPrompted) return;
    state = true;
  }

  Future<void> allow() async {
    await ref.read(localStoreProvider).setOverlayPrompted();
    state = false;
    await ref.read(tvNativeProvider).requestOverlayPermission();
  }

  Future<void> later() async {
    await ref.read(localStoreProvider).setOverlayPrompted();
    state = false;
  }
}
