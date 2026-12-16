import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

String _cell(Object? v) {
  final s = v?.toString() ?? '';
  return RegExp('[;"\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
}

/// Isi CSV yang terbuka rapi di Excel (pemisah titik koma seperti setelan
/// regional Indonesia). Padanan `lib/csv.ts` di web.
String buildCsv(List<List<Object?>> rows) =>
    rows.map((r) => r.map(_cell).join(';')).join('\r\n');

/// Tulis CSV (BOM UTF-8) ke berkas sementara lalu buka lembar "Bagikan":
/// simpan ke HP, kirim WhatsApp, email, dsb.
Future<void> shareCsv(String filename, List<List<Object?>> rows) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsString('﻿${buildCsv(rows)}', flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      subject: filename,
    ),
  );
}
