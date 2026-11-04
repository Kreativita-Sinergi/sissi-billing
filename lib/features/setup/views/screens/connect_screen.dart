import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Server belum terjangkau (internet putus / server lokal mati). TV menunggu
/// sambil mencoba ulang sendiri; **Ganti Server** membuka pilihan server.
class ConnectScreen extends ConsumerWidget {
  const ConnectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(deviceControllerProvider);
    final server = view.serverUrl == null
        ? '-'
        : displayServer(view.serverUrl!);
    final cloud = view.serverUrl == null || isDefaultServer(view.serverUrl!);
    final calm = Motion.reduced(context);

    Widget icon = Container(
      width: 132,
      height: 132,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.orange.withValues(alpha: 0.14),
        border: Border.all(
          color: AppColors.orange.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: const Icon(
        Icons.wifi_tethering_rounded,
        size: 64,
        color: AppColors.orange,
      ),
    );
    if (!calm) {
      icon = icon
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 1,
            end: 1.06,
            duration: 1200.ms,
            curve: Curves.easeInOut,
          );
    }

    return Scaffold(
      body: AnimatedBackdrop(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(96, 72, 96, 64),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(height: 64),
              ),
              const Spacer(),
              icon,
              const SizedBox(height: 40),
              const Text('Menghubungkan ke server…', style: AppText.headline),
              const SizedBox(height: 16),
              Text(
                view.setupError ??
                    'Sebentar, TV sedang tersambung ke Sissi Billing.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 12),
              Text(
                cloud
                    ? 'Pastikan TV tersambung ke internet. TV mencoba lagi otomatis.'
                    : 'Pastikan PC server menyala dan TV di Wi-Fi/LAN yang sama. '
                          'TV mencoba lagi otomatis.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.textFaint),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TvButton(
                    label: 'Coba sekarang',
                    icon: Icons.refresh_rounded,
                    primary: true,
                    autofocus: true,
                    onPressed: () =>
                        ref.read(deviceControllerProvider.notifier).boot(),
                  ),
                  const SizedBox(width: 24),
                  TvButton(
                    label: 'Ganti Server',
                    icon: Icons.settings_ethernet_rounded,
                    onPressed: () =>
                        ref.read(deviceControllerProvider.notifier).openSetup(),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Server $server',
                style: AppText.label.copyWith(color: AppColors.textFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
