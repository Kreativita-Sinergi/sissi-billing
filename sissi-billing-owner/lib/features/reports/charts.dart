import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';

// Grafik bersama Beranda & Laporan. Padanan `features/dashboard/charts.tsx`.

/// Urutan tetap: oranye Sissi dulu, lalu charcoal, teal, ungu, kuning, biru,
/// merah muda.
const chartColors = [
  AppColors.primary,
  AppColors.charcoal,
  AppColors.chartTeal,
  AppColors.purple,
  AppColors.chartAmber,
  AppColors.info,
  AppColors.chartPink,
];
Color chartColor(int i) => chartColors[i % chartColors.length];

/// Batas atas sumbu yang "bulat" (1, 2, 2,5, 4, 5 × 10ⁿ) dengan ruang 15%.
double niceMax(num max) {
  if (max <= 0) return 1000;
  final target = max * 1.15;
  final mag = math.pow(10, (math.log(target) / math.ln10).floor()).toDouble();
  for (final m in const [1, 2, 2.5, 4, 5, 10]) {
    if (m * mag >= target) return m * mag;
  }
  return 10 * mag;
}

const _axis = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w600,
  color: AppColors.muted,
);

class EmptyChart extends StatelessWidget {
  const EmptyChart({this.height = 120, super.key});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text('Belum ada data', style: AppText.sub),
  );
}

FlTitlesData _titles({
  required double max,
  required String Function(double) left,
  required Widget Function(double, TitleMeta) bottom,
  double leftWidth = 60,
}) => FlTitlesData(
  topTitles: const AxisTitles(),
  rightTitles: const AxisTitles(),
  leftTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: leftWidth,
      interval: max / 4,
      getTitlesWidget: (v, meta) => SideTitleWidget(
        meta: meta,
        child: Text(left(v), maxLines: 1, style: _axis),
      ),
    ),
  ),
  bottomTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: 26,
      interval: 1,
      getTitlesWidget: bottom,
    ),
  ),
);

FlGridData _grid(double max) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: max / 4,
  getDrawingHorizontalLine: (_) =>
      const FlLine(color: AppColors.line, strokeWidth: 1),
);

const _tipTitle = TextStyle(
  fontFamily: 'PlusJakartaSans',
  fontSize: 11,
  fontWeight: FontWeight.w600,
  color: Colors.white70,
);
const _tipValue = TextStyle(
  fontSize: 13.5,
  fontWeight: FontWeight.w800,
  color: Colors.white,
);

/// Batang pendapatan per hari; [highlightLast] menyorot hari ini.
class RevenueBarChart extends StatelessWidget {
  const RevenueBarChart({
    required this.points,
    this.height = 210,
    this.highlightLast = true,
    super.key,
  });
  final List<SeriesPoint> points;
  final double height;
  final bool highlightLast;

  static String _day(String label) => Fmt.dayShort(DateTime.parse(label));

  @override
  Widget build(BuildContext context) {
    final n = points.length;
    if (n == 0) return EmptyChart(height: height);
    final max = niceMax(points.map((p) => p.revenue).reduce(math.max));
    final every = (n / 6).ceil();
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: max,
          gridData: _grid(max),
          borderData: FlBorderData(show: false),
          titlesData: _titles(
            max: max,
            left: Fmt.rupiahCompact,
            bottom: (v, meta) {
              final i = v.toInt();
              // Yang terakhir selalu berlabel: itu hari paling baru.
              if (i < 0 || i >= n || (n - 1 - i) % every != 0) {
                return const SizedBox();
              }
              final label = _day(points[i].label);
              return SideTitleWidget(
                meta: meta,
                child: Text(
                  n > 7 ? label.split(' ').last : label.split(',').first,
                  style: _axis,
                ),
              );
            },
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.charcoal,
              tooltipBorderRadius: BorderRadius.circular(12),
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItem: (_, i, _, _) {
                final p = points[i];
                return BarTooltipItem(
                  '${_day(p.label)}\n',
                  _tipTitle,
                  children: [
                    TextSpan(text: Fmt.rupiah(p.revenue), style: _tipValue),
                    TextSpan(text: '\n${p.sessions} transaksi'),
                  ],
                );
              },
            ),
          ),
          barGroups: [
            for (final (i, p) in points.indexed)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: p.revenue.toDouble(),
                    width: n > 60
                        ? 2
                        : n > 20
                        ? 5
                        : n > 10
                        ? 12
                        : 22,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    color: highlightLast && i == n - 1
                        ? AppColors.primary
                        : AppColors.primary.withValues(alpha: .5),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Area per jam (00–23): pendapatan, atau jumlah transaksi ([useSessions]).
class HourlyAreaChart extends StatelessWidget {
  const HourlyAreaChart({
    required this.points,
    this.height = 190,
    this.useSessions = false,
    super.key,
  });
  final List<SeriesPoint> points;
  final double height;
  final bool useSessions;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return EmptyChart(height: height);
    final top = points
        .map((p) => useSessions ? p.sessions : p.revenue)
        .reduce(math.max);
    // Jumlah transaksi: kelipatan 4 supaya garis bantu bilangan bulat.
    final max = useSessions
        ? math.max(4, (top * 1.25 / 4).ceil() * 4).toDouble()
        : niceMax(top);
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: max,
          gridData: _grid(max),
          borderData: FlBorderData(show: false),
          titlesData: _titles(
            max: max,
            leftWidth: useSessions ? 30 : 60,
            left: (v) => useSessions ? '${v.round()}' : Fmt.rupiahCompact(v),
            bottom: (v, meta) {
              final i = v.toInt();
              if (i < 0 || i >= points.length || i % 4 != 0) {
                return const SizedBox();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text('${points[i].label}:00', style: _axis),
              );
            },
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.charcoal,
              tooltipBorderRadius: BorderRadius.circular(12),
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    'Jam ${points[s.x.toInt()].label}:00\n',
                    _tipTitle,
                    children: [
                      TextSpan(
                        text: Fmt.rupiah(points[s.x.toInt()].revenue),
                        style: _tipValue,
                      ),
                      TextSpan(
                        text: '\n${points[s.x.toInt()].sessions} transaksi',
                      ),
                    ],
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (final (i, p) in points.indexed)
                  FlSpot(
                    i.toDouble(),
                    (useSessions ? p.sessions : p.revenue).toDouble(),
                  ),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppColors.primary,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withValues(alpha: .26),
                    AppColors.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Donat + legenda untuk komposisi (konsol, metode bayar).
class DonutChart extends StatelessWidget {
  const DonutChart({
    required this.items,
    this.labelOf,
    this.size = 132,
    super.key,
  });
  final List<NamedValue> items;
  final String Function(String name)? labelOf;
  final double size;

  @override
  Widget build(BuildContext context) {
    final total = items.fold(0, (a, e) => a + e.value);
    if (total == 0) return EmptyChart(height: size);
    return Row(
      children: [
        SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: items.length > 1 ? 2 : 0,
                  centerSpaceRadius: size * .33,
                  sections: [
                    for (final (i, e) in items.indexed)
                      PieChartSectionData(
                        value: e.value.toDouble(),
                        color: chartColor(i),
                        radius: size * .16,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Total', style: AppText.caption),
                  Text(Fmt.rupiahCompact(total), style: AppText.money),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: [
              for (final (i, e) in items.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: chartColor(i),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          labelOf?.call(e.name) ?? e.name,
                          style: AppText.sub.copyWith(color: AppColors.ink),
                        ),
                      ),
                      Text(
                        '${(e.value * 100 / total).round()}%',
                        style: AppText.sub,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Peringkat dengan batang horizontal.
class RankingBars extends StatelessWidget {
  const RankingBars({
    required this.items,
    required this.valueLabel,
    this.captionOf,
    this.max = 8,
    super.key,
  });
  final List<NamedValue> items;
  final String Function(NamedValue) valueLabel;
  final String Function(NamedValue)? captionOf;
  final int max;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyChart();
    final top = items.take(max).toList();
    final best = top.map((e) => e.value).fold(1, math.max);
    return Column(
      spacing: 12,
      children: [
        for (final (i, e) in top.indexed)
          Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? AppColors.primaryDark
                          : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: i == 0 ? Colors.white : AppColors.sub,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      e.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold.copyWith(fontSize: 13),
                    ),
                  ),
                  if (captionOf != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(captionOf!(e), style: AppText.caption),
                    ),
                  Text(
                    valueLabel(e),
                    style: AppText.money.copyWith(fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: e.value / best,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceAlt,
                  color: i == 0
                      ? AppColors.primary
                      : AppColors.charcoal.withValues(alpha: .65),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
