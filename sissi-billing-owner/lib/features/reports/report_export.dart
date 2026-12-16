import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';

String _hours(int s) => (s / 3600).toStringAsFixed(1).replaceAll('.', ',');

/// Seluruh laporan dalam satu CSV bersekat (ringkasan + tiap rincian).
List<List<Object?>> reportCsv(Report r) {
  List<List<Object?>> section(
    String title,
    List<String> header,
    Iterable<List<Object?>> rows,
  ) => [
    [],
    [title],
    header,
    ...rows,
  ];
  return [
    ['Laporan Sissi Billing', '${r.from} s/d ${r.to}'],
    ['Pendapatan', r.revenue],
    ['Sewa', r.rental],
    ['F&B', r.fnb],
    ['Diskon', r.discount],
    ['Transaksi', r.transactions],
    ['Sesi', r.sessions],
    ['Jam main', _hours(r.playSeconds)],
    ['Transaksi dibatalkan', r.voided],
    ['Isi ulang saldo', r.topups],
    ['Dibayar pakai saldo', r.balanceUsed],
    ...section(
      'Harian',
      ['Tanggal', 'Pendapatan', 'Transaksi'],
      r.daily.map((p) => [p.label, p.revenue, p.sessions]),
    ),
    ...section(
      'Per jam',
      ['Jam', 'Pendapatan', 'Transaksi'],
      r.hourly.map((p) => ['${p.label}:00', p.revenue, p.sessions]),
    ),
    ...section(
      'Per stasiun',
      ['Stasiun', 'Pendapatan', 'Sesi', 'Jam main'],
      r.byStation.map((e) => [e.name, e.value, e.count, _hours(e.seconds)]),
    ),
    ...section(
      'Per konsol',
      ['Konsol', 'Pendapatan', 'Sesi', 'Jam main'],
      r.byConsole.map((e) => [e.name, e.value, e.count, _hours(e.seconds)]),
    ),
    ...section(
      'Metode bayar',
      ['Metode', 'Total', 'Transaksi'],
      r.byPaymentMethod.map(
        (e) => [Fmt.paymentMethod(e.name), e.value, e.count],
      ),
    ),
    ...section(
      'Produk terlaris',
      ['Produk', 'Pendapatan', 'Terjual'],
      r.topProducts.map((e) => [e.name, e.value, e.count]),
    ),
    ...section(
      'Per kasir',
      ['Kasir', 'Total', 'Transaksi'],
      r.byCashier.map((e) => [e.name, e.value, e.count]),
    ),
  ];
}

List<List<Object?>> monthlyCsv(MonthlyRecap r) {
  List<Object?> row(String label, MonthRecap m) => [
    label, m.revenue, m.rental, m.fnb, m.discount, m.transactions, //
    m.sessions, _hours(m.playSeconds), m.topups, m.balanceUsed, m.cashIn,
    m.voided,
  ];
  return [
    ['Rekap bulanan Sissi Billing', '${r.year}'],
    [],
    [
      'Bulan', 'Pendapatan', 'Sewa', 'F&B', 'Diskon', 'Transaksi', 'Sesi', //
      'Jam main', 'Isi ulang saldo', 'Dibayar pakai saldo', 'Uang masuk',
      'Dibatalkan',
    ],
    for (final m in r.months) row(months[m.month - 1], m),
    row('Total', r.total),
  ];
}
