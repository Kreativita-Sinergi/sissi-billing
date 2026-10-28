import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';
import 'package:sissi_billing_tv/features/system/controllers/app_lifecycle_controller.dart';

part 'session_watcher.g.dart';

/// Pengawas waktu yang tetap jalan saat HDMI di depan: memicu peringatan
/// dan "waktu habis" dari hitungan lokal, kalau-kalau pesan WebSocket
/// terlambat atau terlewat.
@Riverpod(keepAlive: true)
void sessionWatcher(Ref ref) {
  final alerts = ref.read(alertsControllerProvider.notifier);
  final native = ref.read(tvNativeProvider);
  var overlayShown = false;
  String? lastClock;

  /// Saat HDMI di depan dan waktu tinggal sedikit, tampilkan badge hitung
  /// mundur di atas game; tutup lagi begitu aplikasi kembali ke depan.
  void syncOverlay(LiveSession? live, String stationName) {
    final background = !ref
        .read(appLifecycleControllerProvider.notifier)
        .isForeground;
    final remaining = live?.remainingSeconds ?? 0;
    final show =
        background &&
        live != null &&
        live.isPackage &&
        live.isRunning &&
        remaining > 0 &&
        live.isWarning;
    if (!show) {
      if (overlayShown) {
        native.hideCountdown();
        overlayShown = false;
        lastClock = null;
      }
      return;
    }
    final clock = formatHms(remaining).replaceFirst(RegExp('^00:'), '');
    if (clock == lastClock) return;
    lastClock = clock;
    overlayShown = true;
    native.showCountdown(
      title: 'SISA WAKTU · $stationName'.toUpperCase(),
      clock: clock,
      urgent: remaining <= 60,
    );
  }

  void check() {
    final view = ref.read(deviceControllerProvider);
    final live = LiveSession.from(view, DateTime.now());
    syncOverlay(live, view.station?.name ?? '');
    if (live == null) return;
    final id = live.session.id;
    final booked = live.session.bookedMinutes;
    if (live.isEnded) {
      alerts.timeUp(alertKey(id, booked, 'timeup'));
      return;
    }
    if (!live.isPackage || !live.isRunning) return;
    final remaining = live.remainingSeconds ?? 0;
    if (remaining <= 0) {
      alerts.timeUp(alertKey(id, booked, 'timeup'));
    } else if (live.isWarning) {
      // Sekali di batas peringatan, sekali lagi di menit terakhir.
      final last = live.minutesLeft <= 1 && live.warnSeconds > 60;
      alerts.warning(
        key: alertKey(id, booked, last ? 'last' : 'warn'),
        minutesLeft: live.minutesLeft,
      );
    }
  }

  final timer = Timer.periodic(const Duration(seconds: 1), (_) => check());
  ref
    ..onDispose(() {
      timer.cancel();
      if (overlayShown) native.hideCountdown();
    })
    ..listen(
      deviceControllerProvider.select((s) => s.station?.status),
      (_, status) {
        if (status == StationStatus.ended) check();
      },
    );
}
