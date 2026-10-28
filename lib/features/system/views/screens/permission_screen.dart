import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/system/controllers/system_controller.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Langkah pertama setelah instalasi: izin "Tampilkan di atas aplikasi lain".
/// Kembali dari Pengaturan dengan izin aktif → lanjut sendiri ke setup.
class PermissionScreen extends ConsumerWidget {
  const PermissionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(overlayPermissionProvider);
    final controller = ref.read(overlayPermissionProvider.notifier);
    final calm = Motion.reduced(context);

    final (String? note, Color noteColor) = switch (gate) {
      OverlayGate.stillMissing => (
        'Izin belum aktif. Pastikan sakelar Sissi Billing sudah dinyalakan, '
            'lalu tekan Kembali.',
        AppColors.paused,
      ),
      OverlayGate.unavailable => (
        'TV ini tidak punya menu izin tersebut. Lewati saja — aplikasi tetap '
            'berjalan, tetapi Waktu Habis tidak bisa muncul di atas game.',
        AppColors.ended,
      ),
      _ => (null, AppColors.textMuted),
    };

    Widget features = const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Feature(
          icon: Icons.timer_off_rounded,
          text: 'Layar Waktu Habis muncul di atas game',
        ),
        _Feature(
          icon: Icons.hourglass_bottom_rounded,
          text: 'Hitung mundur 5 menit terakhir tampil di pojok layar',
        ),
        _Feature(
          icon: Icons.power_settings_new_rounded,
          text: 'Aplikasi terbuka sendiri saat TV dinyalakan',
        ),
      ],
    );
    if (!calm) {
      features = features
          .animate()
          .fadeIn(duration: 500.ms)
          .slideX(begin: -0.04);
    }

    return Scaffold(
      body: AnimatedBackdrop(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(96, 72, 96, 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BrandLogo(height: 64),
                  const SizedBox(width: 32),
                  Container(width: 2, height: 48, color: AppColors.outline),
                  const SizedBox(width: 32),
                  const Text('Persiapan TV', style: AppText.title),
                  const Spacer(),
                  const _StepChip(),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.layers_rounded,
                          size: 88,
                          color: AppColors.orange,
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Izinkan tampil di atas game',
                          style: AppText.headline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Saat PlayStation dimainkan, game menutupi aplikasi ini. '
                          'Dengan izin "Tampilkan di atas aplikasi lain", Sissi Billing '
                          'tetap bisa memberi tahu pemain:',
                          style: AppText.body.copyWith(fontSize: 30),
                        ),
                        const SizedBox(height: 32),
                        features,
                      ],
                    ),
                  ),
                  const SizedBox(width: 72),
                  Expanded(
                    flex: 9,
                    child: FocusTraversalGroup(
                      child: GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Caranya', style: AppText.titleSmall),
                            const SizedBox(height: 20),
                            const _Step(n: 1, text: 'Tekan Buka Pengaturan'),
                            const _Step(
                              n: 2,
                              text:
                                  'Pilih Sissi Billing, lalu nyalakan izinnya',
                            ),
                            const _Step(
                              n: 3,
                              text: 'Tekan Kembali — aplikasi lanjut sendiri',
                            ),
                            const SizedBox(height: 12),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 250),
                              child: note == null
                                  ? const SizedBox(width: double.infinity)
                                  : Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: noteColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: noteColor.withValues(
                                            alpha: 0.5,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        note,
                                        style: AppText.body.copyWith(
                                          color: noteColor,
                                          fontSize: 24,
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 12),
                            TvButton(
                              label: gate == OverlayGate.stillMissing
                                  ? 'Buka Pengaturan Lagi'
                                  : 'Buka Pengaturan',
                              icon: Icons.settings_rounded,
                              primary: true,
                              autofocus: true,
                              expand: true,
                              onPressed: gate == OverlayGate.unavailable
                                  ? null
                                  : controller.openSettings,
                            ),
                            const SizedBox(height: 16),
                            TvButton(
                              label: 'Lewati untuk sekarang',
                              expand: true,
                              autofocus: gate == OverlayGate.unavailable,
                              onPressed: controller.skip,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Bisa diaktifkan nanti di Setelan → Aplikasi → Akses aplikasi khusus '
                '→ Tampilkan di atas aplikasi lain.',
                style: AppText.body.copyWith(
                  color: AppColors.textFaint,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.orange.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.orange.withValues(alpha: 0.5)),
    ),
    child: Text(
      'Langkah 1 dari 3 · Izin → Server → Pasangkan',
      style: AppText.label.copyWith(color: AppColors.orangeSoft),
    ),
  );
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: AppColors.orange, size: 36),
        ),
        const SizedBox(width: 24),
        Expanded(child: Text(text, style: AppText.bodyStrong)),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.surfaceHigh,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$n',
            style: AppText.bodyStrong.copyWith(color: AppColors.orange),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(child: Text(text, style: AppText.body)),
      ],
    ),
  );
}
