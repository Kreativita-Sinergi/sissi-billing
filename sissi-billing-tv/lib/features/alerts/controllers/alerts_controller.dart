import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/config/app_config.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/alerts/models/alert_models.dart';
import 'package:sissi_billing_tv/features/system/controllers/app_lifecycle_controller.dart';

part 'alerts_controller.g.dart';

/// Kunci anti-dobel peringatan: sesi + durasi paket, supaya setelah "Tambah
/// Waktu" peringatan berikutnya tetap muncul.
String alertKey(String sessionId, int bookedMinutes, String stage) =>
    '$sessionId:$bookedMinutes:$stage';

/// Banner, overlay, dan toast di atas semua layar. Bila aplikasi sedang
/// tertutup HDMI, peringatan juga dikirim sebagai Toast Android dan "waktu
/// habis" membawa aplikasi ke depan.
@Riverpod(keepAlive: true)
class AlertsController extends _$AlertsController {
  int _seq = 0;
  final _timers = <String, Timer>{};
  final _warned = <String>{};
  final _timedUp = <String>{};

  @override
  AlertsState build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
    });
    return const AlertsState();
  }

  TvNative get _native => ref.read(tvNativeProvider);
  bool get _background =>
      !ref.read(appLifecycleControllerProvider.notifier).isForeground;

  void _expire(String key, Duration after, void Function() clear) {
    _timers[key]?.cancel();
    _timers[key] = Timer(after, clear);
  }

  void identify(String name) {
    state = state.copyWith(identifyName: name);
    _expire(
      'identify',
      AppConfig.identifyDuration,
      () => state = state.copyWith(identifyName: null),
    );
  }

  void message(String text, {String from = ''}) {
    if (text.trim().isEmpty) return;
    state = state.copyWith(
      message: MessageAlert(id: ++_seq, text: text, from: from),
    );
    if (_background) {
      _native.showToast(from.isEmpty ? text : '$from: $text');
    }
    _expire(
      'message',
      AppConfig.messageDuration,
      () => state = state.copyWith(message: null),
    );
  }

  void toast(String text, {ToastTone tone = ToastTone.info}) {
    state = state.copyWith(
      toast: ToastAlert(id: ++_seq, text: text, tone: tone),
    );
    _expire(
      'toast',
      AppConfig.toastDuration,
      () => state = state.copyWith(toast: null),
    );
  }

  /// Sisa waktu ≤ batas peringatan. Dipanggil dari pesan `warning` server
  /// maupun hitungan lokal; tiap [key] hanya sekali (lihat [alertKey]).
  void warning({required String key, required int minutesLeft}) {
    if (!_warned.add(key)) return;
    state = state.copyWith(
      warning: WarningAlert(id: ++_seq, minutesLeft: minutesLeft),
    );
    if (_background) {
      _native.showToast('Sissi Billing: sisa waktu $minutesLeft menit');
    }
    _expire(
      'warning',
      const Duration(seconds: 12),
      () => state = state.copyWith(warning: null),
    );
  }

  /// Waktu paket habis: tampilkan layar Waktu Habis di depan game.
  /// [paid]: sudah lunas dibayar di muka, tidak perlu ke kasir.
  void timeUp(String key, {bool paid = false}) {
    if (!_timedUp.add(key)) return;
    if (_background) {
      _native
        ..showToast(
          paid
              ? 'Waktu habis — terima kasih sudah bermain!'
              : 'Waktu habis — silakan ke kasir',
        )
        ..bringToFront();
    }
  }
}
