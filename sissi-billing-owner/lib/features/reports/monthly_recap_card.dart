import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/reports/report_export.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';
import 'package:sissi_billing_owner/features/transactions/csv.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';

final monthlyRecapProvider = FutureProvider.autoDispose
    .family<MonthlyRecap, int>((ref, year) {
      ref
        ..cacheFor()
        ..watch(refreshSignal('transactions'));
      return ref
          .watch(apiProvider)
          .get(
            '/reports/monthly',
            MonthlyRecap.fromJson,
            params: {'year': '$year'},
          );
    });

/// Rekap keuangan per bulan dalam satu tahun. Ketuk bulan untuk membuka
/// laporan lengkapnya.
class MonthlyRecapCard extends ConsumerStatefulWidget {
  const MonthlyRecapCard({required this.onPickMonth, super.key});
  final ValueChanged<DayRange> onPickMonth;

  @override
  ConsumerState<MonthlyRecapCard> createState() => _MonthlyRecapCardState();
}

class _MonthlyRecapCardState extends ConsumerState<MonthlyRecapCard> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final recap = ref.watch(monthlyRecapProvider(_year));
    return SectionCard(
      title: 'Rekap bulanan',
      subtitle: 'Ketuk bulan untuk laporan lengkapnya',
      icon: Icons.date_range_rounded,
      child: Column(
        children: [
          Row(
            children: [
              IconButton.outlined(
                onPressed: _year <= 2024 ? null : () => setState(() => _year--),
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: 'Tahun sebelumnya',
              ),
              SizedBox(
                width: 64,
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
              ),
              IconButton.outlined(
                onPressed: _year >= now.year
                    ? null
                    : () => setState(() => _year++),
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: 'Tahun berikutnya',
              ),
              const Spacer(),
              AppButton(
                'CSV',
                icon: Icons.ios_share_rounded,
                small: true,
                kind: ButtonKind.outline,
                onPressed: recap.hasValue
                    ? () => shareCsv(
                        'rekap_bulanan_$_year.csv',
                        monthlyCsv(recap.requireValue),
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AsyncView(
            value: recap,
            onRetry: () => ref.invalidate(monthlyRecapProvider(_year)),
            builder: (r) {
              final shown = r.months
                  .where((m) => _year < now.year || m.month <= now.month)
                  .toList();
              final best = shown.map((m) => m.revenue).fold(1, math.max);
              return Column(
                children: [
                  for (final m in shown.reversed) ...[
                    _MonthRow(
                      m,
                      months[m.month - 1],
                      share: m.revenue / best,
                      onTap: () => widget.onPickMonth(
                        monthRange(_year, m.month, now),
                      ),
                    ),
                    const Divider(),
                  ],
                  _MonthRow(r.total, 'Total $_year'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow(this.m, this.label, {this.share, this.onTap});
  final MonthRecap m;
  final String label;

  /// 0..1 terhadap bulan terbaik; null = baris total.
  final double? share;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final total = share == null;
    final empty = !total && m.transactions == 0 && m.topups == 0;
    if (empty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppText.sub)),
            const Text('Belum ada transaksi', style: AppText.caption),
          ],
        ),
      );
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: AppText.title)),
                Text(Fmt.rupiah(m.revenue), style: AppText.money),
              ],
            ),
            if (share != null) ...[
              const SizedBox(height: 5),
              FractionallySizedBox(
                widthFactor: share!.clamp(.04, 1),
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 5),
            Text(
              'Sewa ${Fmt.rupiah(m.rental)} · F&B ${Fmt.rupiah(m.fnb)}'
              '${m.discount > 0 ? ' · Diskon ${Fmt.rupiah(m.discount)}' : ''}',
              style: AppText.sub,
            ),
            Text.rich(
              TextSpan(
                text:
                    '${Fmt.number(m.transactions)} transaksi · ${Fmt.hours(m.playSeconds)} main',
                children: [
                  if (m.voided > 0)
                    TextSpan(
                      text: ' · ${m.voided} batal',
                      style: const TextStyle(color: AppColors.danger),
                    ),
                ],
              ),
              style: AppText.sub,
            ),
            Text(
              'Uang masuk ${Fmt.rupiah(m.cashIn)}',
              style: AppText.sub.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
