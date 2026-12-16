/// Konstanta aplikasi pemilik.
abstract final class AppConfig {
  /// Server bawaan (internet). Rental dengan server lokal menggantinya lewat
  /// **Ganti server** di layar masuk. Build dengan bawaan lain:
  /// `flutter build apk --dart-define=SERVER_URL=http://192.168.1.5:8080`.
  static const serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://apibilling.sissi.id',
  );

  /// Alamat web publik (halaman booking & QR meja) untuk server internet.
  /// Server lokal menyajikan webnya sendiri.
  static const webUrl = String.fromEnvironment(
    'WEB_URL',
    defaultValue: 'https://billing.sissi.id',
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
}
