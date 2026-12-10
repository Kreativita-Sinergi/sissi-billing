import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/calls/views/widgets/extend_dialog.dart';
import 'package:sissi_billing_tv/features/calls/views/widgets/order_menu_dialog.dart';
import 'package:sissi_billing_tv/features/device/controllers/live_session_provider.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';
import 'package:sissi_billing_tv/features/station/controllers/play_controller.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/bill_panel.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/countdown_ring.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/rolling_text.dart';
import 'package:sissi_billing_tv/shared/widgets/status_chip.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Sesi berjalan / dijeda: hitung mundur (paket) atau hitung naik (argo).
class PlayingView extends ConsumerWidget {
  const PlayingView({required this.device, required this.station, super.key});

  final DeviceState device;
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveSessionProvider);
    if (live == null) return const SizedBox.shrink();
    final sending = ref.watch(callControllerProvider);

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: Center(
                  child: _Timer(live: live, station: station),
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                flex: 9,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Sisakan ruang info sesi + kerangka tagihan; sisanya
                    // untuk baris pesanan (≈ 44 px per baris).
                    final rows = ((constraints.maxHeight - 610) / 44)
                        .floor()
                        .clamp(1, 8);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SessionInfo(
                          live: live,
                          station: station,
                          packages: device.packages,
                        ),
                        const SizedBox(height: 20),
                        BillPanel(
                          live: live,
                          packages: device.packages,
                          maxOrders: rows,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FocusTraversalGroup(
          child: Row(
            children: [
              TvButton(
                label: 'Mulai Main',
                icon: Icons.sports_esports_rounded,
                primary: true,
                autofocus: true,
                onPressed: () =>
                    ref.read(playControllerProvider.notifier).openConsole(),
              ),
              const SizedBox(width: 24),
              TvButton(
                label: 'Pesan Makanan',
                icon: Icons.restaurant_menu_rounded,
                onPressed: device.products.isEmpty
                    ? null
                    : () => showOrderMenu(context, device.products),
              ),
              if (live.isPackage) ...[
                const SizedBox(width: 24),
                TvButton(
                  label: 'Tambah Waktu',
                  icon: Icons.more_time_rounded,
                  onPressed: () => showExtendDialog(
                    context,
                    device.packages,
                    station.consoleType,
                  ),
                ),
              ],
              const Spacer(),
              TvButton(
                label: 'Panggil Kasir',
                icon: Icons.notifications_active_rounded,
                busy: sending,
                onPressed: () =>
                    ref.read(callControllerProvider.notifier).help(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Timer extends StatelessWidget {
  const _Timer({required this.live, required this.station});
  final LiveSession live;
  final Station station;

  @override
  Widget build(BuildContext context) {
    final urgent = live.isWarning && live.isRunning;
    final color = live.isPaused
        ? AppColors.paused
        : (urgent ? AppColors.ended : AppColors.running);
    final seconds = live.isPackage
        ? (live.remainingSeconds ?? 0)
        : live.playedSeconds;
    // Argo: cincin terisi per jam bermain.
    final progress = live.isPackage
        ? (live.progress ?? 0)
        : (live.playedSeconds % 3600) / 3600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CountdownRing(
          size: 640,
          progress: progress,
          color: color,
          urgent: urgent,
          pulsing: !live.isPaused,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                live.isPackage ? 'SISA WAKTU' : 'WAKTU MAIN',
                style: AppText.label.copyWith(color: color, letterSpacing: 4),
              ),
              const SizedBox(height: 16),
              RollingText(
                formatHms(seconds),
                down: live.isPackage,
                style: AppText.hero.copyWith(
                  fontSize: 120,
                  color: urgent ? const Color(0xFFFFD4D4) : Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              if (live.isPackage)
                Text(
                  live.endsWall == null
                      ? ''
                      : 'Selesai pukul ${formatClock(live.endsWall!)}',
                  style: AppText.bodyStrong.copyWith(
                    color: AppColors.textMuted,
                  ),
                )
              else
                Column(
                  children: [
                    Text(
                      'Perkiraan biaya sewa',
                      style: AppText.body.copyWith(fontSize: 24),
                    ),
                    RollingText(
                      formatRupiah(live.rentalAmount),
                      down: false,
                      style: AppText.title.copyWith(
                        color: AppColors.orange,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: Motion.of(context, Motion.medium),
          child: live.isPaused
              ? const _PausedBanner()
              : urgent
              ? _WarningInline(minutes: live.minutesLeft)
              : const SizedBox(height: 72, key: ValueKey('none')),
        ),
      ],
    );
  }
}

class _WarningInline extends StatelessWidget {
  const _WarningInline({required this.minutes});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    Widget banner = Container(
      key: const ValueKey('warning'),
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 36),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB91C1C), AppColors.ended],
        ),
        borderRadius: BorderRadius.circular(100),
        boxShadow: [
          BoxShadow(
            color: AppColors.ended.withValues(alpha: 0.5),
            blurRadius: 40,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.hourglass_bottom_rounded,
            color: Colors.white,
            size: 40,
          ),
          const SizedBox(width: 14),
          Text(
            'Sisa waktu $minutes menit — tambah waktu?',
            style: AppText.bodyStrong.copyWith(fontSize: 30),
          ),
        ],
      ),
    );
    if (!Motion.reduced(context)) {
      banner = banner
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 1,
            end: 1.04,
            duration: 650.ms,
            curve: Curves.easeInOut,
          );
    }
    return banner;
  }
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner();

  @override
  Widget build(BuildContext context) {
    Widget banner = Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 36),
      decoration: BoxDecoration(
        color: AppColors.paused.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.paused, width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.pause_circle_filled_rounded,
            color: AppColors.paused,
            size: 40,
          ),
          const SizedBox(width: 16),
          Text(
            'Permainan dijeda — waktu berhenti sementara',
            style: AppText.bodyStrong.copyWith(color: AppColors.paused),
          ),
        ],
      ),
    );
    if (!Motion.reduced(context)) {
      banner = banner
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 1, end: 0.6, duration: 1200.ms);
    }
    return banner;
  }
}

class _SessionInfo extends StatelessWidget {
  const _SessionInfo({
    required this.live,
    required this.station,
    required this.packages,
  });
  final LiveSession live;
  final Station station;
  final List<RentalPackage> packages;

  @override
  Widget build(BuildContext context) {
    final session = live.session;
    final statusChip = live.isPaused
        ? const StatusChip(
            label: 'Dijeda',
            icon: Icons.pause_rounded,
            color: AppColors.paused,
          )
        : const StatusChip(
            label: 'Bermain',
            icon: Icons.play_arrow_rounded,
            color: AppColors.running,
          );
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  station.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline,
                ),
              ),
              statusChip,
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (station.consoleType.isNotEmpty)
                StatusChip(label: station.consoleType, color: AppColors.orange),
              StatusChip(
                label: live.isPackage
                    ? session.rentalLabel(packages)
                    : 'Argo · ${formatRupiah(session.currentPricePerHour > 0 ? session.currentPricePerHour : session.pricePerHour)}/jam${session.activeRateName.isEmpty ? '' : ' (${session.activeRateName})'}',
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _Fact(label: 'Mulai', value: formatClock(live.startedWall)),
              if (live.isPackage) ...[
                const SizedBox(width: 48),
                _Fact(
                  label: 'Selesai',
                  value: live.endsWall == null
                      ? '–'
                      : formatClock(live.endsWall!),
                ),
              ],
              if (session.customerName.isNotEmpty) ...[
                const SizedBox(width: 48),
                Expanded(
                  child: _Fact(label: 'Pelanggan', value: session.customerName),
                ),
              ],
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: Motion.of(context, Motion.medium));
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppText.label),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.title.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
