/// Konstanta aplikasi TV.
abstract final class AppConfig {
  /// Server Sissi Billing. TV tidak memilih server sendiri — semuanya online
  /// di server ini. Untuk build khusus (mis. uji di server lokal):
  /// `flutter build apk --dart-define=SERVER_URL=http://192.168.1.5:8080`.
  static const serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://apibilling.sissi.id',
  );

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

  static const identifyDuration = Duration(seconds: 5);
  static const messageDuration = Duration(seconds: 8);
  static const toastDuration = Duration(seconds: 4);

  /// Batas panjang `message` pada `POST /device/call` (validasi server).
  static const callMessageMax = 500;
}
