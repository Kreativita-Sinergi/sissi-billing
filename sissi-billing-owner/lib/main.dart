import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_owner/app/app.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(OwnerApp(store: LocalStore(await SharedPreferences.getInstance())));
}
