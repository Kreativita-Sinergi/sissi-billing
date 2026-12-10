import 'package:flutter/foundation.dart';

/// Konstanta aplikasi PC warnet.
abstract final class AppConfig {
  /// Server bawaan saat pertama dipasang. Rental dengan server lokal mengganti
  /// alamatnya di layar pengaturan (Ctrl+Shift+F12 + PIN), mis. `192.168.1.5`.
  /// Build khusus: `flutter build windows --dart-define=SERVER_URL=http://192.168.1.5:8080`.
  static const serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://apibilling.sissi.id',
  );

  /// PIN admin bawaan untuk membuka pengaturan di PC (ganti setelah dipasang).
  static const defaultAdminPin = String.fromEnvironment(
    'ADMIN_PIN',
    defaultValue: '2580',
  );

  /// Mode kios: layar kunci penuh + always-on-top, tombol keluar diblokir,
  /// otomatis jalan saat Windows login. Mati bawaan di build debug supaya
  /// pengembang tidak terkunci; paksa dengan `--dart-define=KIOSK=true`.
  // Nilai bawaan berbeda antara debug & rilis, jadi tidak "redundant".
  // ignore: avoid_redundant_argument_values
  static const kiosk = bool.fromEnvironment('KIOSK', defaultValue: !kDebugMode);

  /// Salah PIN admin sebanyak ini → tunggu [pinCooldown].
  static const pinMaxAttempts = 3;
  static const pinCooldown = Duration(seconds: 30);

  static const apiPrefix = '/api/v1';
  static const defaultPort = 8080;

  /// Jeda sambung ulang WebSocket: 1s → 2s → 5s → 10s (batas).
  static const reconnectBackoff = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
  ];

  /// Cadangan bila WebSocket diam: tarik `GET /device/state` berkala.
  static const pollInterval = Duration(seconds: 30);

  /// Bawaan masa tenggang offline bila server lama tidak mengirimnya.
  static const defaultOfflineGraceMinutes = 10;

  static const identifyDuration = Duration(seconds: 5);
  static const messageDuration = Duration(seconds: 8);

  /// Batas panjang `message` pada `POST /device/call` (validasi server).
  static const callMessageMax = 500;
}
