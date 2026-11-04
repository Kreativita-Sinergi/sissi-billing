import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_pc/app/app.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/platform/pc_window.dart';
import 'package:sissi_billing_pc/core/storage/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final prefs = await SharedPreferences.getInstance();
  final store = LocalStore(prefs);
  // Pertama kali dipasang: pakai server bawaan build (bisa diganti di admin).
  if (store.serverUrl == null) {
    final url = normalizeServerUrl(AppConfig.serverUrl);
    if (url != null) await store.setServerUrl(url);
  }
  await PcWindow.init();
  runApp(
    ProviderScope(
      overrides: [localStoreProvider.overrideWithValue(store)],
      child: const SissiPcApp(),
    ),
  );
}
