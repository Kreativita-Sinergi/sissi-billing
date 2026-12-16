import 'package:flutter/services.dart';

typedef BtPrinter = ({String name, String address});

/// Jembatan ke Android (lihat `MainActivity.kt`): printer Bluetooth, RawBT,
/// dan dialog cetak sistem.
abstract final class Native {
  static const _ch = MethodChannel('sissi_billing_owner/native');

  /// Perangkat Bluetooth yang sudah dipasangkan di Setelan HP. Meminta izin
  /// Bluetooth bila belum ada.
  static Future<List<BtPrinter>> bondedPrinters() async {
    final list = await _ch.invokeListMethod<Map<dynamic, dynamic>>('bonded');
    return [
      for (final m in list ?? const <Map<dynamic, dynamic>>[])
        (name: m['name'] as String, address: m['address'] as String),
    ];
  }

  static Future<void> printBluetooth(String address, Uint8List data) =>
      _ch.invokeMethod('printBluetooth', {'address': address, 'data': data});

  /// False bila aplikasi RawBT belum dipasang.
  static Future<bool> printRawBt(String base64) async =>
      await _ch.invokeMethod<bool>('printRawBt', {'data': base64}) ?? false;

  /// Dialog cetak Android (printer WiFi/USB, atau simpan PDF).
  static Future<void> printHtml(String title, String html) =>
      _ch.invokeMethod('printHtml', {'title': title, 'html': html});

  static Future<void> openBluetoothSettings() =>
      _ch.invokeMethod('bluetoothSettings');
}
