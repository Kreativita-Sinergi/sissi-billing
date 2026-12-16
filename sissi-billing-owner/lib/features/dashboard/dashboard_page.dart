import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/dashboard/live_stations.dart';
import 'package:sissi_billing_owner/features/dashboard/onboarding_card.dart';
import 'package:sissi_billing_owner/features/reports/branches_card.dart';
import 'package:sissi_billing_owner/features/reports/charts.dart';
import 'package:sissi_billing_owner/features/reports/reports_page.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

final dashboardProvider = FutureProvider.autoDispose<Dashboard>((ref) {
  ref
    ..cacheFor()
    ..watch(refreshSignal('dashboard'));
  // Cadangan bila event realtime terlewat.
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.watch(apiProvider).get('/dashboard', Dashboard.fromJson);
});

final _todayBookingsProvider = FutureProvider.autoDispose<List<Booking>>((ref) {
  ref
    ..cacheFor()
    ..watch(refreshSignal('bookings'));
  final now = DateTime.now();
  return ref
      .watch(apiProvider)
      .list(
        '/bookings',
        Booking.fromJson,
        params: {
          'from': Fmt.isoDate(now),
          'to': Fmt.isoDate(DateTime(now.year, now.month, now.day + 1)),
        },
      );
});

String greeting(int hour) => switch (hour) {
  < 11 => 'Selamat pagi',
  < 15 => 'Selamat siang',
  < 18 => 'Selamat sore',
  _ => 'Selamat malam',
};

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return PageBody(
      onRefresh: () async {
        ref
          ..invalidate(branchesProvider)
          ..invalidate(_todayBookingsProvider);
        unawaited(ref.read(realtimeProvider.notifier).refresh());
        await ref
            .refresh(dashboardProvider.future)
            .then((_) {}, onError: (_) {});
      },
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${greeting(DateTime.now().hour)}, ${auth.user?.name ?? ''}',
              style: AppText.h1,
            ),
            Text(Fmt.dayLong(DateTime.now()), style: AppText.sub),
          ],
        ),
        if (auth.isOwner) const OnboardingCard(),
        AsyncView(
          value: ref.watch(dashboardProvider),
          loading: const LoadingState(label: 'Menyiapkan ringkasan…'),
          onRetry: () => ref.invalidate(dashboardProvider),
          builder: _Body.new,
        ),
        if (auth.isOwner) const BranchesCard(),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.d);
  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    final yesterday = d.revenueYesterday;
    final delta = yesterday == 0
        ? null
        : (d.revenueToday - yesterday) * 100 / yesterday;
    final used = d.stationsBusy + d.stationsEnded;
    final usable = d.stationsTotal == 0 ? 1 : d.stationsTotal;
    final total7 = d.last7Days.fold(0, (a, p) => a + p.revenue);
    final hero = HighlightCard(
      label: 'Pendapatan hari ini',
      value: Fmt.rupiah(d.revenueToday),
      caption: delta == null
          ? 'Kemarin ${Fmt.rupiah(yesterday)}'
          : '${delta >= 0 ? '▲' : '▼'} ${delta.abs().toStringAsFixed(0)}% dibanding kemarin',
    );
    // Tablet: pendapatan + lima angka lain jadi grid 3 × 2.
    final tablet = isTablet(context);
    final activity = SectionCard(
      title: 'Aktivitas terbaru',
      subtitle: 'Semua kejadian di stasiun',
      icon: Icons.history_rounded,
      child: d.recentEvents.isEmpty
          ? const Text('Belum ada aktivitas.', style: AppText.sub)
          : Column(
              children: [
                for (final (i, e)
                    in d.recentEvents.take(tablet ? 6 : 10).indexed) ...[
                  if (i > 0) const Divider(),
                  _Activity(e),
                ],
              ],
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (!tablet) hero,
        ResponsiveGrid(
          minWidth: tablet ? 190 : 150,
          maxColumns: 3,
          equalHeight: true,
          children: [
            if (tablet) hero,
            StatCard(
              label: 'Stasiun terpakai',
              value: '$used / ${d.stationsTotal}',
              icon: Icons.sports_esports_outlined,
              tone: Tone.success,
              progress: used / usable,
              hint: d.stationsEnded > 0
                  ? '${d.stationsEnded} menunggu pembayaran'
                  : 'Okupansi ${(used * 100 / usable).round()}%',
              hintColor: d.stationsEnded > 0 ? AppColors.danger : null,
              onTap: () => context.go('/monitor'),
            ),
            StatCard(
              label: 'Transaksi',
              value: Fmt.number(d.transactionsToday),
              icon: Icons.receipt_long_outlined,
              tone: Tone.purple,
              hint: 'Rata-rata ${Fmt.rupiah(d.avgTicketToday)}',
              onTap: () => context.go('/transaksi'),
            ),
            StatCard(
              label: 'Total jam main',
              value: Fmt.hours(d.playSecondsToday),
              icon: Icons.timer_outlined,
              tone: Tone.info,
              hint: '${d.sessionsToday} sesi dimulai hari ini',
            ),
            StatCard(
              label: 'Sewa hari ini',
              value: Fmt.rupiah(d.rentalToday),
              icon: Icons.local_cafe_outlined,
              tone: Tone.teal,
              hint: 'F&B ${Fmt.rupiah(d.fnbToday)}',
            ),
            StatCard(
              label: 'Perangkat online',
              value: '${d.devicesOnline} / ${d.devicesTotal}',
              icon: Icons.tv_rounded,
              tone: d.devicesOnline == d.devicesTotal
                  ? Tone.success
                  : Tone.danger,
              hint: d.openCalls > 0
                  ? '${d.openCalls} panggilan belum ditangani'
                  : 'Semua panggilan tertangani',
              hintColor: d.openCalls > 0 ? AppColors.primaryDark : null,
              onTap: () => context.go('/perangkat'),
            ),
          ],
        ),
        CardColumns(
          children: [
            const LiveStations(),
            // Tablet: kartu terpanjang lebih dulu supaya kolomnya seimbang.
            if (tablet) activity,
            SectionCard(
              title: 'Pendapatan 7 hari',
              subtitle: 'Total ${Fmt.rupiah(total7)}',
              icon: Icons.bar_chart_rounded,
              child: RevenueBarChart(points: d.last7Days),
            ),
            const _UpcomingBookings(),
            SectionCard(
              title: 'Jam ramai hari ini',
              subtitle: 'Pendapatan per jam',
              icon: Icons.schedule_rounded,
              child: HourlyAreaChart(points: d.hourlyToday),
            ),
            SectionCard(
              title: 'Pendapatan per konsol',
              subtitle: 'Hari ini',
              icon: Icons.sports_esports_outlined,
              child: DonutChart(items: d.consoleUsage),
            ),
            SectionCard(
              title: 'F&B terlaris',
              subtitle: 'Hari ini',
              icon: Icons.local_cafe_outlined,
              child: RankingBars(
                items: d.topProducts,
                max: 5,
                valueLabel: (e) => '${e.count}×',
                captionOf: (e) => Fmt.rupiahCompact(e.value),
              ),
            ),
            if (!tablet) activity,
          ],
        ),
      ],
    );
  }
}

class _Activity extends StatelessWidget {
  const _Activity(this.e);
  final SessionEvent e;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (e.type) {
      'start' => (Icons.play_arrow_rounded, Tone.success),
      'paid' => (Icons.account_balance_wallet_outlined, Tone.primary),
      'timeup' => (Icons.alarm_rounded, Tone.danger),
      'extend' => (Icons.more_time_rounded, Tone.info),
      'order' => (Icons.local_cafe_outlined, Tone.purple),
      'pause' => (Icons.pause_rounded, Tone.warning),
      _ => (Icons.info_outline_rounded, Tone.neutral),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          IconTile(icon, tone: tone, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.stationName, style: AppText.bold),
                Text(e.message, style: AppText.sub),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(Fmt.ago(e.createdAt), style: AppText.caption),
        ],
      ),
    );
  }
}

class _UpcomingBookings extends ConsumerWidget {
  const _UpcomingBookings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final items =
        (ref.watch(_todayBookingsProvider).value ?? const <Booking>[])
            .where((b) => b.status == 'booked' && b.endAt.isAfter(now))
            .toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return SectionCard(
      title: 'Booking hari ini',
      subtitle: items.isEmpty
          ? 'Belum ada yang memesan'
          : '${items.length} pemesan belum datang',
      icon: Icons.calendar_month_outlined,
      action: TextButton(
        onPressed: () => context.go('/booking'),
        child: const Text('Jadwal'),
      ),
      child: items.isEmpty
          ? const Text(
              'Tawarkan booking ke pelanggan yang ingin main di jam ramai.',
              style: AppText.sub,
            )
          : Column(
              children: [
                for (final b in items.take(8))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Pill(Fmt.time(b.startAt), tone: Tone.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${b.customerName} · ${b.stationName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bold,
                          ),
                        ),
                        Text(
                          Fmt.minutes(b.durationMinutes),
                          style: AppText.sub,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
