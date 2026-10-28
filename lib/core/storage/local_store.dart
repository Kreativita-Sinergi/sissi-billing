import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'local_store.g.dart';

/// Penyimpanan permanen TV: alamat server, token perangkat, dan penanda
/// sekali-tampil.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kServer = 'server_url';
  static const _kToken = 'device_token';
  static const _kOverlayPrompted = 'overlay_prompted';

  String? get serverUrl => _prefs.getString(_kServer);

  /// Pakai [url] sebagai server. Bila berbeda dari yang tersimpan (mis. TV
  /// dulu dipasangkan ke server lokal), token lama dibuang supaya TV
  /// mendaftar ulang dan menampilkan kode pairing baru.
  Future<void> pinServer(String url) async {
    if (serverUrl == url) return;
    await _prefs.remove(_kToken);
    await _prefs.setString(_kServer, url);
  }

  Future<void> setServerUrl(String? value) => value == null
      ? _prefs.remove(_kServer)
      : _prefs.setString(_kServer, value);

  String? get token => _prefs.getString(_kToken);
  Future<void> setToken(String? value) =>
      value == null ? _prefs.remove(_kToken) : _prefs.setString(_kToken, value);

  bool get overlayPrompted => _prefs.getBool(_kOverlayPrompted) ?? false;
  Future<void> setOverlayPrompted() => _prefs.setBool(_kOverlayPrompted, true);
}

/// Di-override di `main()` dengan instance yang sudah dimuat.
@Riverpod(keepAlive: true)
LocalStore localStore(Ref ref) =>
    throw UnimplementedError('localStoreProvider harus di-override di main()');
