import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tv_native.g.dart';

/// Jembatan ke kode Kotlin (`MethodChannel('sissi/tv')`). Semua method aman
/// dipanggil di platform tanpa implementasi (mengembalikan `false`).
class TvNative {
  const TvNative([this._channel = const MethodChannel('sissi/tv')]);

  final MethodChannel _channel;

  Future<bool> _invoke(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      log('sissi/tv $method gagal: ${e.message}', name: 'TvNative');
      return false;
    }
  }

  /// Buka input HDMI (PlayStation). `false` bila TV tidak mendukung.
  Future<bool> openHdmi() => _invoke('openHdmi');

  /// Bawa aplikasi ke depan (butuh izin tampil di atas aplikasi lain bila
  /// dipanggil dari latar belakang).
  Future<bool> bringToFront() => _invoke('bringToFront');

  /// Toast Android — tetap terlihat walau HDMI sedang di depan.
  Future<bool> showToast(String text) => _invoke('showToast', {'text': text});

  /// Badge hitung mundur di atas game (butuh izin overlay).
  Future<bool> showCountdown({
    required String title,
    required String clock,
    bool urgent = false,
  }) => _invoke('showCountdown', {
    'title': title,
    'clock': clock,
    'urgent': urgent,
  });

  Future<bool> hideCountdown() => _invoke('hideCountdown');

  Future<bool> canDrawOverlays() => _invoke('canDrawOverlays');
  Future<bool> requestOverlayPermission() =>
      _invoke('requestOverlayPermission');

  Future<bool> startKeepAlive() => _invoke('startKeepAlive');
  Future<bool> stopKeepAlive() => _invoke('stopKeepAlive');
}

@Riverpod(keepAlive: true)
TvNative tvNative(Ref ref) => const TvNative();
