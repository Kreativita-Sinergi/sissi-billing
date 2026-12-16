import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/platform/native.dart';
import 'package:sissi_billing_owner/core/print/escpos.dart';
import 'package:sissi_billing_owner/core/print/receipt.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

enum PrintMethod { dialog, bluetooth, rawbt }

/// Printer struk HP / tablet ini (tidak dikirim ke server).
@immutable
class PrinterPrefs {
  const PrinterPrefs({
    this.method = PrintMethod.dialog,
    this.paper = 58,
    this.name = '',
    this.address = '',
  });
  final PrintMethod method;

  /// Lebar kertas: 58 atau 80 mm.
  final int paper;
  final String name;
  final String address;

  PrinterPrefs copyWith({
    PrintMethod? method,
    int? paper,
    String? name,
    String? address,
  }) => PrinterPrefs(
    method: method ?? this.method,
    paper: paper ?? this.paper,
    name: name ?? this.name,
    address: address ?? this.address,
  );
}

final printerProvider = NotifierProvider<Printer, PrinterPrefs>(Printer.new);

class Printer extends Notifier<PrinterPrefs> {
  // Dua struk berurutan tidak boleh tercampur di kertas.
  Future<void> _queue = Future.value();

  @override
  PrinterPrefs build() {
    final p = ref.watch(localStoreProvider).prefs;
    return PrinterPrefs(
      method:
          PrintMethod.values.asNameMap()[p.getString('printer.method')] ??
          PrintMethod.dialog,
      paper: p.getInt('printer.paper') == 80 ? 80 : 58,
      name: p.getString('printer.name') ?? '',
      address: p.getString('printer.address') ?? '',
    );
  }

  Future<void> update(PrinterPrefs v) async {
    state = v;
    final p = ref.read(localStoreProvider).prefs;
    await p.setString('printer.method', v.method.name);
    await p.setInt('printer.paper', v.paper);
    await p.setString('printer.name', v.name);
    await p.setString('printer.address', v.address);
  }

  Future<void> printReceipt(Transaction t, Settings? s) =>
      _print(t.number, receiptLines(t, s));

  Future<void> printShift(Shift sh, Settings? s) => _print(
    'tutup-kas-${sh.openedAt.toLocal().toIso8601String().substring(0, 10)}',
    shiftLines(sh, s),
  );

  Future<void> printTest(Settings? s) =>
      _print('tes-cetak', testLines(s, state.paper));

  Future<void> _print(String title, List<ReceiptLine> lines) async {
    final prefs = state;
    try {
      switch (prefs.method) {
        case PrintMethod.dialog:
          await Native.printHtml(title, toHtml(lines, prefs.paper));
        case PrintMethod.rawbt:
          final ok = await Native.printRawBt(
            base64Encode(toEscPos(lines, prefs.paper)),
          );
          if (!ok) {
            Toast.error(
              'RawBT belum dipasang',
              'Pasang aplikasi RawBT dari Play Store, lalu coba lagi.',
            );
          }
        case PrintMethod.bluetooth:
          if (prefs.address.isEmpty) {
            Toast.error(
              'Printer belum dipilih',
              'Pilih printer di Pengaturan → Printer struk.',
            );
            return;
          }
          final data = toEscPos(lines, prefs.paper);
          final job = _queue.then(
            (_) => Native.printBluetooth(prefs.address, data),
          );
          _queue = job.then((_) {}, onError: (_) {});
          await job;
      }
    } on PlatformException catch (e) {
      Toast.error('Gagal mencetak', printerError(e));
    }
  }
}

String printerError(PlatformException e) => switch (e.code) {
  'permission' => 'Izinkan akses Bluetooth untuk Sissi Billing di Setelan HP.',
  'off' => 'Bluetooth mati. Nyalakan dulu, lalu coba lagi.',
  'unsupported' => 'HP / tablet ini tidak punya Bluetooth.',
  _ =>
    'Printer tidak merespons. Pastikan printer menyala, dekat, dan tidak sedang dipakai perangkat lain.',
};
