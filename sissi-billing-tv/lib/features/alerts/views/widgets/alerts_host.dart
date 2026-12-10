import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/alerts/models/alert_models.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Lapisan di atas semua layar & dialog: pil koneksi, banner peringatan,
/// pesan kasir, toast, dan overlay "Kenali TV". Tidak pernah mengambil fokus.
class AlertsHost extends ConsumerWidget {
  const AlertsHost({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertsControllerProvider);
    final phase = ref.watch(deviceControllerProvider.select((s) => s.phase));
    final link = ref.watch(deviceControllerProvider.select((s) => s.link));
    final offline =
        (phase == AppPhase.ready || phase == AppPhase.pairing) &&
        link == LinkStatus.offline;
    final duration = Motion.of(context, Motion.medium);

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: ExcludeFocus(
            child: IgnorePointer(
              child: Material(
                type: MaterialType.transparency,
                child: Stack(
                  children: [
                    // Pil koneksi (atas tengah).
                    Positioned(
                      top: 36,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _SlideSwitcher(
                          duration: duration,
                          from: const Offset(0, -1),
                          child: offline ? const _OfflinePill() : null,
                        ),
                      ),
                    ),
                    // Pesan dari kasir (kanan).
                    Positioned(
                      top: 150,
                      right: 64,
                      width: 720,
                      child: _SlideSwitcher(
                        duration: duration,
                        from: const Offset(1.2, 0),
                        child: alerts.message == null
                            ? null
                            : _MessageBanner(
                                key: ValueKey(alerts.message!.id),
                                message: alerts.message!,
                              ),
                      ),
                    ),
                    // Toast (bawah tengah).
                    Positioned(
                      bottom: 170,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _SlideSwitcher(
                          duration: duration,
                          from: const Offset(0, 1),
                          child: alerts.toast == null
                              ? null
                              : _Toast(
                                  key: ValueKey(alerts.toast!.id),
                                  toast: alerts.toast!,
                                ),
                        ),
                      ),
                    ),
                    // "Kenali TV".
                    Positioned.fill(
                      child: AnimatedSwitcher(
                        duration: duration,
                        child: alerts.identifyName == null
                            ? const SizedBox.shrink()
                            : _IdentifyOverlay(
                                key: ValueKey(alerts.identifyName),
                                name: alerts.identifyName!,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideSwitcher extends StatelessWidget {
  const _SlideSwitcher({
    required this.duration,
    required this.from,
    required this.child,
  });

  final Duration duration;
  final Offset from;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Motion.emphasized,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: from, end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }
}

class _OfflinePill extends StatelessWidget {
  const _OfflinePill();

  @override
  Widget build(BuildContext context) {
    Widget dot = Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(
        color: AppColors.ended,
        shape: BoxShape.circle,
      ),
    );
    if (!Motion.reduced(context)) {
      dot = dot
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 1, end: 0.25, duration: 700.ms);
    }
    return Container(
      key: const ValueKey('offline'),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.bgRaised.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: AppColors.ended.withValues(alpha: 0.7),
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot,
          const SizedBox(width: 14),
          Text(
            'Terputus — menyambung ulang…',
            style: AppText.bodyStrong.copyWith(fontSize: 24),
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, super.key});
  final MessageAlert message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.bgRaised.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.orange, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.35),
            blurRadius: 50,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_rounded, size: 56, color: AppColors.orange),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.from.isEmpty
                      ? 'PESAN DARI KASIR'
                      : 'PESAN DARI ${message.from.toUpperCase()}',
                  style: AppText.label.copyWith(color: AppColors.orange),
                ),
                const SizedBox(height: 8),
                Text(message.text, style: AppText.title.copyWith(fontSize: 36)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.toast, super.key});
  final ToastAlert toast;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (toast.tone) {
      ToastTone.success => (AppColors.running, Icons.check_circle_rounded),
      ToastTone.error => (AppColors.ended, Icons.error_rounded),
      ToastTone.info => (AppColors.orange, Icons.info_rounded),
    };
    return Container(
      constraints: const BoxConstraints(maxWidth: 1300),
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color, width: 3),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 40),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 44),
          const SizedBox(width: 18),
          Flexible(
            child: Text(
              toast.text,
              style: AppText.bodyStrong.copyWith(fontSize: 30),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentifyOverlay extends StatelessWidget {
  const _IdentifyOverlay({required this.name, super.key});
  final String name;

  @override
  Widget build(BuildContext context) {
    Widget title = Text(
      name,
      textAlign: TextAlign.center,
      style: AppText.hero.copyWith(
        fontSize: 260,
        color: AppColors.orange,
        letterSpacing: -6,
      ),
    );
    if (!Motion.reduced(context)) {
      title = title
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 1, end: 0.2, duration: 450.ms)
          .scaleXY(begin: 1, end: 1.04, duration: 450.ms);
    }
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.85),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'TV INI ADALAH',
              style: AppText.label.copyWith(fontSize: 32, letterSpacing: 8),
            ),
            const SizedBox(height: 24),
            title,
          ],
        ),
      ),
    );
  }
}
