import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/reports/branches_card.dart';
import 'package:sissi_billing_owner/features/reports/charts.dart';
import 'package:sissi_billing_owner/features/reports/monthly_recap_card.dart';
import 'package:sissi_billing_owner/features/reports/report_export.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';
import 'package:sissi_billing_owner/features/transactions/csv.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

final reportProvider = FutureProvider.autoDispose<Report>((ref) {
  ref
    ..cacheFor()
    ..watch(refreshSignal('transactions'));
  final r = ref.watch(reportRangeProvider);
  return ref
      .watch(apiProvider)
      .get(
        '/reports',
        Report.fromJson,
        params: {'from': Fmt.isoDate(r.from), 'to': Fmt.isoDate(r.to)},
      );
});

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  final _top = GlobalKey();

  void _setRange(DayRange r) =>
      ref.read(reportRangeProvider.notifier).range = r;

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(reportRangeProvider);
    final report = ref.watch(reportProvider);
    final presets = reportPresets(DateTime.now());
    final custom = !presets.containsValue(range);
    return PageBody(
      onRefresh: () async {
        ref
          ..invalidate(monthlyRecapProvider)
          ..invalidate(branchesProvider);
        await ref.refresh(reportProvider.future).then((_) {}, onError: (_) {});
      },
      children: [
        ChipRow(
          key: _top,
          children: [
            for (final p in presets.entries)
              ChoiceTag(
                p.key,
                selected: p.value == range,
                onTap: () => _setRange(p.value),
              ),
            ChoiceTag(
              custom
                  ? '${Fmt.date(range.from)} – ${Fmt.date(range.to)}'
                  : 'Pilih tanggal',
              icon: Icons.calendar_month_outlined,
              selected: custom,
              onTap: () async {
                final r = await pickRange(context, range);
                if (r != null && mounted) _setRange(r);
              },
            ),
          ],
        ),
        AsyncView(
          value: report,
          loading: const LoadingState(label: 'Menghitung laporan…'),
          onRetry: () => ref.invalidate(reportProvider),
          // Angka rentang lama diredupkan sampai yang baru datang.
          builder: (r) => AnimatedOpacity(
            opacity: report.isLoading ? .5 : 1,
            duration: const Duration(milliseconds: 200),
            child: _ReportBody(r),
          ),
        ),
        MonthlyRecapCard(
          onPickMonth: (r) {
            _setRange(r);
            Scrollable.maybeOf(
              _top.currentContext ?? context,
            )?.position.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          },
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody(this.r);
  final Report r;

  @override
  Widget build(BuildContext context) {
    final days = r.daily.length;
    String? pct(int v) => r.revenue == 0
        ? null
        : '${(v * 100 / r.revenue).round()}% dari pendapatan';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        HighlightCard(
          label: 'Total pendapatan',
          value: Fmt.rupiah(r.revenue),
          caption: days > 1
              ? 'Rata-rata ${Fmt.rupiah(r.revenue ~/ days)}/hari'
              : null,
          action: AppButton(
            'CSV',
            icon: Icons.ios_share_rounded,
            small: true,
            kind: ButtonKind.outline,
            onPressed: () =>
                shareCsv('laporan_${r.from}_${r.to}.csv', reportCsv(r)),
          ),
        ),
        ResponsiveGrid(
          minWidth: 150,
          maxColumns: 3,
          equalHeight: true,
          children: [
            StatCard(
              label: 'Sewa',
              value: Fmt.rupiah(r.rental),
              icon: Icons.sports_esports_outlined,
              tone: Tone.success,
              hint: pct(r.rental),
            ),
            StatCard(
              label: 'F&B',
              value: Fmt.rupiah(r.fnb),
              icon: Icons.local_cafe_outlined,
              tone: Tone.teal,
              hint: pct(r.fnb),
            ),
            StatCard(
              label: 'Transaksi',
              value: Fmt.number(r.transactions),
              icon: Icons.receipt_long_outlined,
              tone: Tone.purple,
              hint: 'Rata-rata ${Fmt.rupiah(r.avgTicket)}',
            ),
            StatCard(
              label: 'Total jam main',
              value: Fmt.hours(r.playSeconds),
              icon: Icons.timer_outlined,
              tone: Tone.info,
              hint:
                  '${Fmt.number(r.sessions)} sesi · rata-rata ${Fmt.duration(r.avgSessionSeconds)}',
            ),
            StatCard(
              label: 'Isi ulang saldo',
              value: Fmt.rupiah(r.topups),
              icon: Icons.account_balance_wallet_outlined,
              hint: '${Fmt.rupiah(r.balanceUsed)} dipakai bayar',
            ),
            StatCard(
              label: 'Diskon & batal',
              value: Fmt.rupiah(r.discount),
              icon: Icons.discount_outlined,
              tone: Tone.warning,
              hint: '${r.voided} transaksi dibatalkan',
              hintColor: r.voided > 0 ? AppColors.danger : null,
            ),
          ],
        ),
        SectionCard(
          title: 'Pendapatan harian',
          subtitle:
              '${Fmt.date(DateTime.parse(r.from))} – ${Fmt.date(DateTime.parse(r.to))}',
          icon: Icons.bar_chart_rounded,
          child: RevenueBarChart(points: r.daily, highlightLast: false),
        ),
        CardColumns(
          children: [
            SectionCard(
              title: 'Jam ramai',
              subtitle: 'Jumlah transaksi per jam',
              icon: Icons.schedule_rounded,
              child: HourlyAreaChart(points: r.hourly, useSessions: true),
            ),
            SectionCard(
              title: 'Per jenis konsol',
              icon: Icons.sports_esports_outlined,
              child: Column(
                children: [
                  DonutChart(items: r.byConsole),
                  if (r.byConsole.isNotEmpty) const Divider(height: 24),
                  for (final c in r.byConsole)
                    InfoRow(
                      c.name,
                      '${Fmt.hours(c.seconds)} · ${c.count} sesi',
                    ),
                ],
              ),
            ),
            SectionCard(
              title: 'Performa stasiun',
              subtitle: 'Jam main · pendapatan',
              icon: Icons.tv_rounded,
              child: RankingBars(
                items: r.byStation,
                max: 12,
                valueLabel: (e) => Fmt.rupiah(e.value),
                captionOf: (e) => Fmt.hours(e.seconds),
              ),
            ),
            SectionCard(
              title: 'Produk terlaris',
              subtitle: 'Pendapatan · jumlah terjual',
              icon: Icons.local_cafe_outlined,
              child: RankingBars(
                items: r.topProducts,
                max: 10,
                valueLabel: (e) => '${e.count}×',
                captionOf: (e) => Fmt.rupiahCompact(e.value),
              ),
            ),
            SectionCard(
              title: 'Metode pembayaran',
              icon: Icons.account_balance_wallet_outlined,
              child: DonutChart(
                items: r.byPaymentMethod,
                labelOf: Fmt.paymentMethod,
              ),
            ),
            SectionCard(
              title: 'Per kasir',
              icon: Icons.groups_outlined,
              child: RankingBars(
                items: r.byCashier,
                valueLabel: (e) => Fmt.rupiah(e.value),
                captionOf: (e) => '${e.count} trx',
              ),
            ),
          ],
        ),
        const BranchesCard(),
      ],
    );
  }
}

/// Angka utama halaman: kartu oranye besar.
class HighlightCard extends StatelessWidget {
  const HighlightCard({
    required this.label,
    required this.value,
    this.caption,
    this.action,
    super.key,
  });
  final String label;
  final String value;
  final String? caption;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.gradientTop, AppColors.gradientBottom],
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.sub.copyWith(color: Colors.white)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: AppText.moneyBig.copyWith(
                    fontSize: 30,
                    color: Colors.white,
                  ),
                ),
              ),
              if (caption != null)
                Text(
                  caption!,
                  style: AppText.sub.copyWith(color: Colors.white),
                ),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}
