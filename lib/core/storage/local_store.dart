import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';

part 'local_store.g.dart';

/// Penyimpanan permanen PC: server, token perangkat, PIN admin, dan potret
/// state terakhir (supaya PC tetap tahu sesinya walau dinyalakan ulang saat
/// server tidak terjangkau).
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kServer = 'server_url';
  static const _kToken = 'device_token';
  static const _kPin = 'admin_pin';
  static const _kSnapshot = 'last_state';
  static const _kSnapshotAt = 'last_state_at';

  String? get serverUrl => _prefs.getString(_kServer);

  /// Ganti server. Token lama dibuang supaya PC mendaftar ulang di server
  /// baru dan menampilkan kode pairing baru.
  Future<void> setServerUrl(String url) async {
    if (serverUrl == url) return;
    await _prefs.remove(_kToken);
    await _prefs.remove(_kSnapshot);
    await _prefs.setString(_kServer, url);
  }

  String? get token => _prefs.getString(_kToken);
  Future<void> setToken(String? value) =>
      value == null ? _prefs.remove(_kToken) : _prefs.setString(_kToken, value);

  String get adminPin => _prefs.getString(_kPin) ?? AppConfig.defaultAdminPin;
  Future<void> setAdminPin(String pin) => _prefs.setString(_kPin, pin);

  /// Potret state terakhir + kapan diterima (jam lokal).
  ({DeviceState state, DateTime receivedAt})? get snapshot {
    final raw = _prefs.getString(_kSnapshot);
    final at = _prefs.getInt(_kSnapshotAt);
    if (raw == null || at == null) return null;
    try {
      final state = DeviceState.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      return (
        state: state,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(at),
      );
    } on Object {
      return null;
    }
  }

  Future<void> saveSnapshot(DeviceState state, DateTime receivedAt) async {
    await _prefs.setString(_kSnapshot, jsonEncode(state.toJson()));
    await _prefs.setInt(_kSnapshotAt, receivedAt.millisecondsSinceEpoch);
  }
}

/// Di-override di `main()` dengan instance yang sudah dimuat.
@Riverpod(keepAlive: true)
LocalStore localStore(Ref ref) =>
    throw UnimplementedError('localStoreProvider harus di-override di main()');
