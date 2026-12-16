import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

extension ShiftX on Shift {
  int get totalSales => cashSales + nonCashSales;
  bool get isClosed => status == 'closed';

  int seconds(DateTime now) {
    final s = (closedAt ?? now).difference(openedAt).inSeconds;
    return s < 0 ? 0 : s;
  }
}

/// +Rp5.000 · -Rp5.000 · Rp0
String signedRupiah(int v) => '${v > 0 ? '+' : ''}${Fmt.rupiah(v)}';

Tone diffTone(int diff) => diff == 0
    ? Tone.success
    : diff > 0
    ? Tone.info
    : Tone.danger;

/// Pilihan cepat riwayat shift (tanpa "Bulan lalu" milik laporan).
Map<String, DayRange> shiftPresets(DateTime now) =>
    reportPresets(now)..remove('Bulan lalu');

/// Shift pada rentang tanggal, termasuk yang masih terbuka.
final shiftHistoryProvider = FutureProvider.autoDispose
    .family<List<Shift>, DayRange>((ref, r) {
      ref
        ..cacheFor()
        ..watch(refreshSignal('shifts'));
      return ref
          .watch(apiProvider)
          .list(
            '/shifts',
            Shift.fromJson,
            params: {'from': Fmt.isoDate(r.from), 'to': Fmt.isoDate(r.to)},
          );
    });

void refreshShifts(WidgetRef ref) {
  ref.read(refreshSignal('shifts').notifier).bump();
  ref.invalidate(currentShiftProvider);
}

List<List<Object?>> shiftsCsv(List<Shift> shifts) => [
  [
    'Kasir', 'Dibuka', 'Ditutup', 'Ditutup oleh', 'Transaksi', 'Batal', //
    'Tunai', 'Non-tunai', 'Total penjualan', 'Isi ulang tunai',
    'Isi ulang non-tunai', 'Modal awal', 'Kas seharusnya', 'Kas dihitung',
    'Selisih', 'Catatan',
  ],
  for (final s in shifts)
    [
      s.userName,
      Fmt.dateTime(s.openedAt),
      if (s.closedAt == null) '' else Fmt.dateTime(s.closedAt!),
      s.closedBy,
      s.transactions,
      s.voided,
      s.cashSales,
      s.nonCashSales,
      s.totalSales,
      s.topupCash,
      s.topupNonCash,
      s.openingCash,
      s.expectedCash,
      s.closingCash ?? '',
      s.difference ?? '',
      s.note,
    ],
];

/// Rincian angka shift: penjualan per metode lalu alur kas laci.
class ShiftSummary extends StatelessWidget {
  const ShiftSummary(this.shift, {super.key});
  final Shift shift;

  @override
  Widget build(BuildContext context) {
    final s = shift;
    return AppCard(
      color: Tone.neutral.bg,
      borderColor: Tone.neutral.bg,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          InfoRow(
            'Transaksi',
            '${s.transactions}${s.voided > 0 ? ' (${s.voided} batal)' : ''}',
          ),
          for (final e in s.byMethod.entries)
            InfoRow(Fmt.paymentMethod(e.key), Fmt.rupiah(e.value)),
          InfoRow('Total penjualan', Fmt.rupiah(s.totalSales), bold: true),
          const Divider(height: 18),
          InfoRow('Modal awal', Fmt.rupiah(s.openingCash)),
          InfoRow('+ Penjualan tunai', Fmt.rupiah(s.cashSales)),
          if (s.topupCash > 0)
            InfoRow('+ Isi ulang saldo tunai', Fmt.rupiah(s.topupCash)),
          if (s.topupNonCash > 0)
            InfoRow('Isi ulang non-tunai', Fmt.rupiah(s.topupNonCash)),
          InfoRow(
            'Kas seharusnya',
            Fmt.rupiah(s.expectedCash),
            bold: true,
            color: Tone.primary.fg,
          ),
          if (s.closingCash != null)
            InfoRow('Kas dihitung', Fmt.rupiah(s.closingCash!), bold: true),
        ],
      ),
    );
  }
}

/// Selisih kas: pas / lebih / kurang.
class DiffPill extends StatelessWidget {
  const DiffPill(this.diff, {super.key});
  final int diff;

  @override
  Widget build(BuildContext context) => Pill(
    diff == 0 ? 'Kas pas' : '${diff > 0 ? '+' : ''}${Fmt.rupiahCompact(diff)}',
    tone: diffTone(diff),
  );
}
