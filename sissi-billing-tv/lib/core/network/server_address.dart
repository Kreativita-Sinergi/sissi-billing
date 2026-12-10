import 'package:sissi_billing_tv/core/config/app_config.dart';

/// Mengubah masukan pengguna menjadi URL server `scheme://host:port`.
/// Null bila tidak sah.
///
/// * `192.168.1.5` / `192.168.1.5:8080` → server lokal, `http` port 8080;
/// * `billing.sissi.id` (nama domain tanpa skema) → server internet, `https` 443;
/// * skema eksplisit dihormati; `https` tanpa port = 443.
String? normalizeServerUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) {
    final host = text.split(':').first.split('/').first;
    final isIp =
        RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host) ||
        host == 'localhost';
    text = '${isIp ? 'http' : 'https'}://$text';
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  final port = uri.hasPort
      ? uri.port
      : (uri.scheme == 'https' ? 443 : AppConfig.defaultPort);
  if (port <= 0 || port > 65535) return null;
  return '${uri.scheme}://${uri.host}:$port';
}

/// URL WebSocket perangkat untuk server [serverUrl]. [appVersion] ikut
/// dikirim supaya kasir melihat versi terbaru setelah APK di-update (server
/// hanya mencatatnya saat TV mendaftar pertama kali).
Uri deviceSocketUri(String serverUrl, String token, {String? appVersion}) {
  final base = Uri.parse(serverUrl);
  return base.replace(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    path: '${AppConfig.apiPrefix}/device/ws',
    queryParameters: {'token': token, 'app_version': ?appVersion},
  );
}

/// `http://192.168.1.5:8080` → `192.168.1.5:8080`, `https://x.id:443` →
/// `x.id` untuk tampilan.
String displayServer(String serverUrl) {
  final uri = Uri.tryParse(serverUrl);
  if (uri == null) return serverUrl;
  if (uri.scheme == 'https' && uri.port == 443) return uri.host;
  return '${uri.host}:${uri.port}';
}

/// URL server bawaan (internet) yang sudah dinormalkan.
String get defaultServerUrl => normalizeServerUrl(AppConfig.serverUrl)!;

/// Apakah [serverUrl] adalah server bawaan (internet).
bool isDefaultServer(String serverUrl) =>
    normalizeServerUrl(serverUrl) == defaultServerUrl;
