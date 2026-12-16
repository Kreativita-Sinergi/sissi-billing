import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final localStoreProvider = Provider<LocalStore>(
  (ref) => throw UnimplementedError('Diisi di main()'),
);

/// Pengaturan yang hanya berlaku di HP / tablet ini (tidak dikirim ke server).
class LocalStore {
  const LocalStore(this.prefs);
  final SharedPreferences prefs;

  static const _auth = 'auth';
  static const _server = 'server_url';

  Map<String, dynamic>? get auth {
    final raw = prefs.getString(_auth);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  Future<void> setAuth(Map<String, dynamic>? value) => value == null
      ? prefs.remove(_auth)
      : prefs.setString(_auth, jsonEncode(value));

  String? get serverUrl => prefs.getString(_server);
  Future<void> setServerUrl(String? v) =>
      v == null ? prefs.remove(_server) : prefs.setString(_server, v);

  bool get soundEnabled => prefs.getBool('sound_enabled') ?? true;
  Future<void> setSoundEnabled({required bool on}) =>
      prefs.setBool('sound_enabled', on);
}
