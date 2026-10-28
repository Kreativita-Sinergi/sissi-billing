/// Konstanta aplikasi TV.
abstract final class AppConfig {
  static const apiPrefix = '/api/v1';
  static const defaultPort = 8080;

  static const discoveryPort = 47900;
  static const discoveryProbe = 'SISSI_BILLING_DISCOVER';
  static const discoveryService = 'sissi-billing';
  static const discoveryTimeout = Duration(seconds: 3);

  /// Jeda sambung ulang WebSocket: 1s → 2s → 5s → 10s (batas).
  static const reconnectBackoff = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
  ];

  /// Cadangan bila WebSocket diam: tarik `GET /device/state` berkala.
  static const pollInterval = Duration(seconds: 30);

  static const identifyDuration = Duration(seconds: 5);
  static const messageDuration = Duration(seconds: 8);
  static const toastDuration = Duration(seconds: 4);

  /// Batas panjang `message` pada `POST /device/call` (validasi server).
  static const callMessageMax = 500;
}
