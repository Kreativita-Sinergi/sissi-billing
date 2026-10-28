import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

class MaintenanceView extends ConsumerWidget {
  const MaintenanceView({required this.station, super.key});
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget icon = Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.paused.withValues(alpha: 0.14),
        border: Border.all(color: AppColors.paused, width: 4),
        boxShadow: [
          BoxShadow(
            color: AppColors.paused.withValues(alpha: 0.3),
            blurRadius: 60,
          ),
        ],
      ),
      child: const Icon(
        Icons.build_rounded,
        size: 110,
        color: AppColors.paused,
      ),
    );
    if (!Motion.reduced(context)) {
      icon = icon
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 1,
            end: 1.05,
            duration: 1800.ms,
            curve: Curves.easeInOut,
          );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 48),
          const Text('Sedang Perawatan', style: AppText.display),
          const SizedBox(height: 16),
          Text(
            '${station.name} sedang dalam perawatan.\nSilakan gunakan stasiun lain atau hubungi kasir.',
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          if (station.note.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(station.note, style: AppText.body),
          ],
          const SizedBox(height: 56),
          TvButton(
            label: 'Panggil Kasir',
            icon: Icons.notifications_active_rounded,
            primary: true,
            autofocus: true,
            busy: ref.watch(callControllerProvider),
            onPressed: () => ref.read(callControllerProvider.notifier).help(),
          ),
        ],
      ),
    );
  }
}
