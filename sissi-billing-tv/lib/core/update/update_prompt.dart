import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/update/app_update.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Memeriksa pembaruan saat aplikasi dibuka lalu tiap 6 jam (aplikasi TV
/// jarang ditutup), dan menawarkannya hanya saat stasiun tidak sedang dipakai.
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  late final AppLifecycleListener _life;
  Timer? _timer;

  UpdateController get _ctrl => ref.read(updateProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Biarkan aplikasi tersambung dulu.
    _timer = Timer(const Duration(seconds: 20), () {
      _ctrl.check();
      _timer = Timer.periodic(const Duration(hours: 6), (_) => _ctrl.check());
    });
    _life = AppLifecycleListener(onResume: _ctrl.resumed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prompt = ref.watch(updateProvider.select((s) => s.prompt));
    final status = ref.watch(
      deviceControllerProvider.select((s) => s.device?.station?.status),
    );
    // Jangan ganggu pelanggan yang sedang main.
    final busy =
        status == StationStatus.running ||
        status == StationStatus.paused ||
        status == StationStatus.ended;
    return Stack(
      children: [
        ExcludeFocus(excluding: prompt && !busy, child: widget.child),
        if (prompt && !busy)
          const Positioned.fill(
            child: ColoredBox(color: Color(0xC0000000), child: _UpdateCard()),
          ),
      ],
    );
  }
}

class _UpdateCard extends ConsumerWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final ctrl = ref.read(updateProvider.notifier);
    final info = s.info!;
    final mb = info.size > 0
        ? ' · ${(info.size / 1048576).toStringAsFixed(0)} MB'
        : '';

    final (
      String message,
      String? label,
      VoidCallback? onPressed,
    ) = switch (s.phase) {
      UpdatePhase.downloading => (
        'Mengunduh… ${(s.progress * 100).round()}%',
        null,
        null,
      ),
      UpdatePhase.ready => (
        'Unduhan selesai. Pilih "Instal" di layar Android. Aplikasi '
            'terbuka lagi setelah terpasang.',
        'Pasang',
        ctrl.install,
      ),
      UpdatePhase.needsPermission => (
        'Izinkan "Instal aplikasi tak dikenal" untuk Sissi Billing di '
            'Setelan, lalu tekan KEMBALI ke sini.',
        'Pasang',
        ctrl.install,
      ),
      UpdatePhase.failed => (
        'Gagal mengunduh atau memasang. Periksa internet lalu coba lagi.',
        'Coba lagi',
        ctrl.download,
      ),
      _ => (
        info.notes.isEmpty ? 'Perbaikan dan fitur baru.' : info.notes,
        'Perbarui sekarang',
        ctrl.download,
      ),
    };

    return Focus(
      // Tombol KEMBALI = "Nanti".
      onKeyEvent: (_, e) {
        if (e is KeyDownEvent &&
            (e.logicalKey == LogicalKeyboardKey.goBack ||
                e.logicalKey == LogicalKeyboardKey.escape) &&
            !info.force) {
          ctrl.later();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Center(
        child:
            Container(
                  width: 1120,
                  padding: const EdgeInsets.fromLTRB(64, 56, 64, 56),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(color: AppColors.outline, width: 2),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.system_update_rounded,
                              size: 56,
                              color: AppColors.orange,
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Versi baru tersedia',
                                    style: AppText.headline.copyWith(
                                      fontSize: 44,
                                    ),
                                  ),
                                  Text(
                                    'Versi ${info.versionName}$mb',
                                    style: AppText.body,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        Text(
                          message,
                          style: AppText.body.copyWith(fontSize: 28),
                        ),
                        if (s.phase == UpdatePhase.downloading) ...[
                          const SizedBox(height: 28),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: s.progress == 0 ? null : s.progress,
                              minHeight: 16,
                              color: AppColors.orange,
                              backgroundColor: AppColors.surfaceHigh,
                            ),
                          ),
                        ],
                        const SizedBox(height: 40),
                        Row(
                          children: [
                            if (label != null)
                              Flexible(
                                child: TvButton(
                                  key: ValueKey(s.phase),
                                  label: label,
                                  icon: Icons.system_update_alt_rounded,
                                  primary: true,
                                  autofocus: true,
                                  onPressed: onPressed,
                                ),
                              ),
                            if (label != null && !info.force)
                              const SizedBox(width: 24),
                            if (!info.force)
                              Flexible(
                                child: TvButton(
                                  // Dipasang ulang supaya dapat fokus saat
                                  // tombol utama hilang (sedang mengunduh).
                                  key: ValueKey('later-${label == null}'),
                                  label: s.phase == UpdatePhase.downloading
                                      ? 'Batal'
                                      : 'Nanti',
                                  autofocus: label == null,
                                  onPressed: ctrl.later,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: Motion.of(context, Motion.medium))
                .scaleXY(begin: 0.96, curve: Motion.ease),
      ),
    );
  }
}
