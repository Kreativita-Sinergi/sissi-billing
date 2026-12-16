import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/features/device/models/device_api_models.dart';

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

  /// Buka input HDMI (PlayStation): [inputId] bila masih ada di TV, selain
  /// itu input HDMI pertama. `false` bila TV tidak mendukung.
  Future<bool> openHdmi({String? inputId}) =>
      _invoke('openHdmi', {'inputId': inputId});

  /// Kirim pesan HDMI-CEC mentah (hex) ke TV. Hanya bisa di STB yang membuka
  /// akses CEC-nya (atau ter-root); selain itu `false`. [oneTouchPlay]: boleh
  /// diganti perintah bawaan Android "tampilkan perangkat ini".
  Future<bool> sendCec(List<String> frames, {required bool oneTouchPlay}) =>
      _invoke('sendCec', {'frames': frames, 'oneTouchPlay': oneTouchPlay});

  /// Input HDMI yang ada di TV ini. Kosong di perangkat tanpa input TV
  /// (tablet, sebagian TV box).
  Future<List<HdmiInput>> listHdmiInputs() async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'listHdmiInputs',
      );
      return [
        for (final m in raw ?? const <Map<Object?, Object?>>[])
          if (m['id'] case final String id when id.isNotEmpty)
            HdmiInput(id: id, label: m['label'] as String? ?? ''),
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException catch (e) {
      log('sissi/tv listHdmiInputs gagal: ${e.message}', name: 'TvNative');
      return const [];
    }
  }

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
