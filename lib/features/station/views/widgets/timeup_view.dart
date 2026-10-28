import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/live_session_provider.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Waktu habis: tagihan akhir dan ajakan ke kasir.
class TimeUpView extends ConsumerWidget {
  const TimeUpView({required this.station, super.key});
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveSessionProvider);
    final calm = Motion.reduced(context);

    Widget badge = Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.ended.withValues(alpha: 0.18),
        border: Border.all(color: AppColors.ended, width: 5),
        boxShadow: [
          BoxShadow(
            color: AppColors.ended.withValues(alpha: 0.5),
            blurRadius: 80,
            spreadRadius: 6,
          ),
        ],
      ),
      child: const Icon(
        Icons.timer_off_rounded,
        size: 110,
        color: AppColors.ended,
      ),
    );
    if (!calm) {
      badge = badge
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 0.95,
            end: 1.06,
            duration: 900.ms,
            curve: Curves.easeInOut,
          );
    }

    return Row(
      children: [
        Expanded(
          flex: 11,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              badge,
              const SizedBox(height: 40),
              Text(
                    'Waktu Habis',
                    style: AppText.hero.copyWith(
                      fontSize: 160,
                      color: Colors.white,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: Motion.of(context, Motion.slow))
                  .slideX(begin: -0.05, curve: Motion.ease),
              const SizedBox(height: 20),
              Text(
                'Silakan ke kasir untuk pembayaran',
                style: AppText.headline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFFFC9C9),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                live == null
                    ? station.name
                    : '${station.name} · lama main ${formatHms(live.playedSeconds)}',
                style: AppText.title.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 56),
              TvButton(
                label: 'Panggil Kasir',
                icon: Icons.notifications_active_rounded,
                primary: true,
                autofocus: true,
                busy: ref.watch(callControllerProvider),
                onPressed: () =>
                    ref.read(callControllerProvider.notifier).help(),
              ),
            ],
          ),
        ),
        const SizedBox(width: 48),
        if (live != null)
          Expanded(
            flex: 8,
            child:
                Center(
                      child: GlassCard(
                        accent: AppColors.ended,
                        padding: const EdgeInsets.all(48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'TOTAL TAGIHAN',
                              style: AppText.label.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              formatRupiah(live.totalAmount),
                              style: AppText.display.copyWith(
                                color: AppColors.orange,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                            _Row('Sewa', live.rentalAmount),
                            _Row('Makanan & minuman', live.session.fnbAmount),
                            if (live.session.customerName.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              Text(
                                'a.n. ${live.session.customerName}',
                                style: AppText.body,
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(
                      delay: calm ? Duration.zero : 200.ms,
                      duration: Motion.of(context, Motion.slow),
                    )
                    .slideY(begin: 0.08, curve: Motion.ease),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.body)),
          Text(formatRupiah(amount), style: AppText.money),
        ],
      ),
    );
  }
}
