import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/print/escpos.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';

// Isi struk & laporan tutup kas. Padanan `lib/receipt.ts`.

List<ReceiptLine> _header(Settings? s) => [
  TextLine(
    s == null || s.businessName.isEmpty ? 'Sissi Billing' : s.businessName,
    center: true,
    bold: true,
    big: true,
  ),
  if (s != null && s.address.isNotEmpty) TextLine(s.address, center: true),
  if (s != null && s.phone.isNotEmpty) TextLine(s.phone, center: true),
];

List<ReceiptLine> receiptLines(Transaction t, Settings? s) => [
  ..._header(s),
  const HrLine(),
  RowLine(t.number, Fmt.dateTime(t.createdAt)),
  if (t.stationName.isNotEmpty) RowLine('Stasiun', t.stationName),
  if (t.customerName.isNotEmpty) RowLine('Pelanggan', t.customerName),
  if (t.playSeconds > 0) RowLine('Lama main', Fmt.duration(t.playSeconds)),
  RowLine('Kasir', t.cashierName),
  const HrLine(),
  for (final it in t.items) ...[
    TextLine(it.name),
    RowLine('  ${it.qty} x ${Fmt.number(it.price)}', Fmt.number(it.subtotal)),
  ],
  const HrLine(),
  if (t.discount > 0) RowLine('Diskon', '-${Fmt.number(t.discount)}'),
  if (t.tax > 0) RowLine('Pajak', Fmt.number(t.tax)),
  RowLine('TOTAL', Fmt.rupiah(t.total), bold: true),
  RowLine(Fmt.paymentMethod(t.paymentMethod), Fmt.rupiah(t.paid)),
  if (t.changeAmount > 0) RowLine('Kembali', Fmt.rupiah(t.changeAmount)),
  if (t.memberBalance != null)
    RowLine('Sisa saldo ${t.memberName}', Fmt.rupiah(t.memberBalance!)),
  if (t.status == 'void') ...[
    const HrLine(),
    const TextLine('*** DIBATALKAN ***', center: true, bold: true),
  ],
  const GapLine(),
  TextLine(
    s == null || s.receiptFooter.isEmpty ? 'Terima kasih!' : s.receiptFooter,
    center: true,
  ),
];

List<ReceiptLine> shiftLines(Shift s, Settings? settings) => [
  ..._header(settings),
  const TextLine('LAPORAN TUTUP KAS', center: true),
  const HrLine(),
  RowLine('Kasir', s.userName),
  RowLine('Buka', Fmt.dateTime(s.openedAt)),
  if (s.closedAt != null) RowLine('Tutup', Fmt.dateTime(s.closedAt!)),
  if (s.closedBy.isNotEmpty) RowLine('Ditutup oleh', s.closedBy),
  const HrLine(),
  RowLine('Transaksi', '${s.transactions}'),
  for (final e in s.byMethod.entries)
    RowLine(Fmt.paymentMethod(e.key), Fmt.rupiah(e.value)),
  RowLine(
    'Total penjualan',
    Fmt.rupiah(s.cashSales + s.nonCashSales),
    bold: true,
  ),
  const HrLine(),
  RowLine('Modal awal', Fmt.rupiah(s.openingCash)),
  RowLine('Penjualan tunai', Fmt.rupiah(s.cashSales)),
  if (s.topupCash > 0)
    RowLine('Isi ulang saldo tunai', Fmt.rupiah(s.topupCash)),
  if (s.topupNonCash > 0)
    RowLine('Isi ulang non-tunai', Fmt.rupiah(s.topupNonCash)),
  RowLine('Kas seharusnya', Fmt.rupiah(s.expectedCash), bold: true),
  if (s.closingCash != null)
    RowLine('Kas dihitung', Fmt.rupiah(s.closingCash!)),
  if (s.difference != null)
    RowLine(
      'Selisih',
      '${s.difference! > 0 ? '+' : ''}${Fmt.rupiah(s.difference!)}',
      bold: true,
    ),
  if (s.note.isNotEmpty) ...[
    const GapLine(),
    TextLine('Catatan: ${s.note}'),
  ],
];

/// Struk contoh dari Pengaturan → Printer struk.
List<ReceiptLine> testLines(Settings? s, int paper) => [
  ..._header(s),
  const HrLine(),
  const TextLine('TES CETAK', center: true, bold: true),
  RowLine('Waktu', Fmt.dateTime(DateTime.now())),
  RowLine('Kertas', '$paper mm'),
  RowLine('TOTAL', Fmt.rupiah(12000), bold: true),
  const HrLine(),
  const TextLine('Bila garis & angka rapi, printer siap.', center: true),
];
