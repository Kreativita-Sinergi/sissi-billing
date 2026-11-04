import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/pairing/views/widgets/pair_code_display.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Kode pasang besar sampai kasir memasangkan TV ini ke sebuah stasiun.
/// Pindah otomatis saat `state.paired == true` tiba.
class PairingScreen extends ConsumerWidget {
  const PairingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(deviceControllerProvider);
    final code = view.device?.pairCode ?? view.pairCode;
    final business = view.device?.businessName ?? '';
    final model = view.model ?? view.device?.deviceName ?? '-';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: AnimatedBackdrop(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(96, 72, 96, 64),
            child: Column(
              children: [
                Row(
                  children: [
                    const BrandLogo(height: 64),
                    const Spacer(),
                    if (business.isNotEmpty)
                      Text(business, style: AppText.titleSmall),
                  ],
                ),
                const Spacer(),
                const Text(
                  'Pasangkan TV ini',
                  style: AppText.display,
                ).animate().fadeIn(duration: Motion.of(context, Motion.slow)),
                const SizedBox(height: 20),
                Text.rich(
                  TextSpan(
                    style: AppText.body.copyWith(fontSize: 32),
                    children: const [
                      TextSpan(text: 'Buka Sissi Billing di PC kasir → '),
                      TextSpan(
                        text: 'Perangkat TV → Pasangkan',
                        style: TextStyle(
                          color: AppColors.orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: ', lalu masukkan kode ini'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 56),
                SizedBox(
                  height: 220,
                  child: Center(
                    child: code == null
                        ? const Text('Mendaftarkan TV…', style: AppText.title)
                        : PairCodeDisplay(code: code),
                  ),
                ),
                const SizedBox(height: 56),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const WaitingDots(),
                    const SizedBox(width: 20),
                    Text(
                      'Menunggu kasir memasangkan…',
                      style: AppText.bodyStrong.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    _Info(
                      icon: Icons.tv_rounded,
                      label: 'Model TV',
                      value: model,
                    ),
                    const SizedBox(width: 56),
                    _Info(
                      icon: Icons.dns_rounded,
                      label: 'Server',
                      value: view.serverUrl == null
                          ? '-'
                          : displayServer(view.serverUrl!),
                    ),
                    const Spacer(),
                    TvButton(
                      label: 'Ganti Server',
                      icon: Icons.settings_ethernet_rounded,
                      compact: true,
                      autofocus: true,
                      onPressed: () => ref
                          .read(deviceControllerProvider.notifier)
                          .openSetup(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 40, color: AppColors.textFaint),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: AppText.label),
            Text(value, style: AppText.bodyStrong),
          ],
        ),
      ],
    );
  }
}
