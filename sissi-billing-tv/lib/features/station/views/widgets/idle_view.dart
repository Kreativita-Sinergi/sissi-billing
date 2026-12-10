import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/calls/models/order_message.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/package_card.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/status_chip.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Stasiun kosong / terkunci: nama besar, tarif, paket, panggil kasir.
class IdleView extends ConsumerWidget {
  const IdleView({required this.device, required this.station, super.key});

  final DeviceState device;
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sending = ref.watch(callControllerProvider);
    final packages = packagesFor(device.packages, station.consoleType);
    const maxShown = 6;
    final shown = packages.take(maxShown).toList();
    final more = packages.length - shown.length;

    Widget name = Text(
      station.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.hero.copyWith(fontSize: 180, letterSpacing: -4),
    );
    if (!Motion.reduced(context)) {
      name = name
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(
            duration: 3200.ms,
            delay: 2400.ms,
            color: AppColors.orangeSoft.withValues(alpha: 0.6),
          );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              const Text('STASIUN', style: AppText.label),
              const SizedBox(height: 8),
              name,
              const SizedBox(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  if (station.consoleType.isNotEmpty)
                    StatusChip(
                      label: station.consoleType,
                      icon: Icons.sports_esports_rounded,
                      color: AppColors.orange,
                      filled: true,
                    ),
                  const StatusChip(
                    label: 'Tersedia',
                    icon: Icons.lock_open_rounded,
                    color: AppColors.running,
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Text(
                device.idleMessage.isEmpty
                    ? 'Silakan hubungi kasir untuk mulai bermain'
                    : device.idleMessage,
                style: AppText.title.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              TvButton(
                label: 'Panggil Kasir',
                icon: Icons.notifications_active_rounded,
                primary: true,
                autofocus: true,
                busy: sending,
                onPressed: () =>
                    ref.read(callControllerProvider.notifier).help(),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        const SizedBox(width: 64),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              GlassCard(
                accent: AppColors.orange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 36,
                  vertical: 28,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.speed_rounded,
                      color: AppColors.orange,
                      size: 48,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            station.activeRateName.isEmpty
                                ? 'Main bebas (argo)'
                                : '${station.activeRateName} sekarang!',
                            style: AppText.bodyStrong.copyWith(
                              color: station.activeRateName.isEmpty
                                  ? null
                                  : AppColors.orange,
                            ),
                          ),
                          Text(
                            station.activeRateName.isNotEmpty &&
                                    station.basePricePerHour !=
                                        station.pricePerHour
                                ? 'Harga normal ${formatRupiah(station.basePricePerHour)} / jam'
                                : station.ratePlanName.isEmpty
                                ? 'Bayar sesuai lama bermain'
                                : station.ratePlanName,
                            style: AppText.body.copyWith(
                              decoration:
                                  station.activeRateName.isNotEmpty &&
                                      station.basePricePerHour >
                                          station.pricePerHour
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatRupiah(station.pricePerHour),
                      style: AppText.headline.copyWith(fontSize: 48),
                    ),
                    const Text(' / jam', style: AppText.body),
                  ],
                ),
              ),
              if (station.nextBooking case final b?)
                if (b.startAt.difference(DateTime.now()).inHours < 6)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: GlassCard(
                      accent: AppColors.orange,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 20,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_available_rounded,
                            color: AppColors.orange,
                            size: 40,
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              'Sudah dibooking pukul ${formatClock(b.startAt.toLocal())}–${formatClock(b.endAt.toLocal())}',
                              style: AppText.bodyStrong,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 32),
              if (shown.isNotEmpty) ...[
                const Text('PILIHAN PAKET', style: AppText.label),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 1.25,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      PackageCard(package: shown[i])
                          .animate()
                          .fadeIn(
                            delay: Motion.reduced(context)
                                ? Duration.zero
                                : (70 * i).ms,
                            duration: Motion.of(context, Motion.medium),
                          )
                          .slideY(begin: 0.15, curve: Motion.ease),
                  ],
                ),
                if (more > 0) ...[
                  const SizedBox(height: 16),
                  Text(
                    '+$more paket lainnya — tanyakan ke kasir',
                    style: AppText.body,
                  ),
                ],
              ],
              const Spacer(),
            ],
          ),
        ),
      ],
    );
  }
}
