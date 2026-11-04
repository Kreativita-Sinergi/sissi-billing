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
        } else if (next == AppPhase.connecting || next == AppPhase.setup) {
          native.stopKeepAlive();
        }
      },
      fireImmediately: true,
    );
}

/// Status langkah izin "Tampilkan di atas aplikasi lain" saat pertama kali
/// aplikasi dibuka.
enum OverlayGate {
  /// Sedang memeriksa izin (tampil splash).
  checking,

  /// Izin belum ada: tampilkan layar izin sebelum setup.
  needed,

  /// Sudah kembali dari Pengaturan tapi izinnya belum aktif.
  stillMissing,

  /// TV ini tidak punya layar pengaturan izin overlay.
  unavailable,

  /// Izin aktif, atau pemilik memilih melewatinya.
  done,
}

/// Langkah pertama setelah aplikasi dipasang: minta izin overlay sebelum
/// memilih server, supaya layar Waktu Habis & hitung mundur bisa tampil di
/// atas game sejak hari pertama. Android tidak memberi izin ini saat
/// instalasi — harus diaktifkan di Pengaturan (atau lewat
/// `scripts/install_tv.sh`, yang memberikannya via adb).
@Riverpod(keepAlive: true)
class OverlayPermission extends _$OverlayPermission {
  bool _openedSettings = false;

  @override
  OverlayGate build() {
    if (ref.read(localStoreProvider).overlayPrompted) return OverlayGate.done;
    // Kembali dari Pengaturan → periksa lagi; lanjut otomatis bila sudah aktif.
    ref.listen(appLifecycleControllerProvider, (prev, next) {
      if (next == AppLifecycleState.resumed &&
          prev != AppLifecycleState.resumed &&
          state != OverlayGate.done) {
        _check();
      }
    });
    _check();
    return OverlayGate.checking;
  }

  Future<void> _check() async {
    // Dipanggil dari build(): `state` baru boleh disentuh setelah jeda async.
    final granted = await ref.read(tvNativeProvider).canDrawOverlays();
    if (!ref.mounted) return;
    if (granted) {
      await ref.read(localStoreProvider).setOverlayPrompted();
      if (ref.mounted) state = OverlayGate.done;
      return;
    }
    if (state == OverlayGate.unavailable) return;
    state = _openedSettings ? OverlayGate.stillMissing : OverlayGate.needed;
  }

  Future<void> openSettings() async {
    _openedSettings = true;
    final opened = await ref.read(tvNativeProvider).requestOverlayPermission();
    if (!ref.mounted) return;
    if (!opened) state = OverlayGate.unavailable;
  }

  Future<void> skip() async {
    await ref.read(localStoreProvider).setOverlayPrompted();
    if (ref.mounted) state = OverlayGate.done;
  }
}
