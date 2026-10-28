import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/live_session_provider.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/idle_view.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/maintenance_view.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/playing_view.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/timeup_view.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/top_bar.dart';
import 'package:sissi_billing_tv/features/system/controllers/system_controller.dart';
import 'package:sissi_billing_tv/features/system/views/widgets/overlay_permission_dialog.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';

/// Layar utama TV yang sudah terpasang. Isinya mengikuti status stasiun.
class StationScreen extends ConsumerStatefulWidget {
  const StationScreen({super.key});

  @override
  ConsumerState<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends ConsumerState<StationScreen> {
  bool _promptOpen = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(overlayPromptProvider, (_, show) {
      if (show && !_promptOpen) _showOverlayPrompt();
    }, fireImmediately: true);
  }

  Future<void> _showOverlayPrompt() async {
    _promptOpen = true;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await showOverlayPermissionDialog(context);
    _promptOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final device = ref.watch(deviceControllerProvider.select((s) => s.device));
    final station = device?.station;
    final status = station?.status ?? StationStatus.idle;
    final warning = ref.watch(
      liveSessionProvider.select(
        (l) => l != null && l.isWarning && l.isRunning,
      ),
    );

    final (tint, intensity) = switch (status) {
      StationStatus.ended => (AppColors.ended, 1.6),
      StationStatus.paused => (AppColors.paused, 0.8),
      StationStatus.running when warning => (AppColors.ended, 1.2),
      StationStatus.running => (AppColors.running, 0.7),
      StationStatus.maintenance => (AppColors.paused, 0.6),
      _ => (AppColors.orange, 1.0),
    };

    final Widget body;
    final String key;
    if (device == null || station == null) {
      key = 'unassigned';
      body = _Unassigned(name: device?.deviceName ?? '');
    } else {
      switch (status) {
        case StationStatus.running || StationStatus.paused
            when station.session != null:
          key = 'playing';
          body = PlayingView(device: device, station: station);
        case StationStatus.ended:
          key = 'timeup';
          body = TimeUpView(station: station);
        case StationStatus.maintenance:
          key = 'maintenance';
          body = MaintenanceView(station: station);
        default:
          key = 'idle';
          body = IdleView(device: device, station: station);
      }
    }

    return PopScope(
      // Tombol Kembali di remote tidak boleh menutup layar billing.
      canPop: false,
      child: Scaffold(
        body: AnimatedBackdrop(
          tint: tint,
          intensity: intensity,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(80, 44, 80, 48),
            child: Column(
              children: [
                TopBar(businessName: device?.businessName ?? ''),
                const SizedBox(height: 32),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Motion.of(context, Motion.slow),
                    switchInCurve: Motion.ease,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.98,
                          end: 1,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey(key), child: body),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Unassigned extends StatelessWidget {
  const _Unassigned({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.link_off_rounded,
            size: 120,
            color: AppColors.orange,
          ),
          const SizedBox(height: 32),
          const Text(
            'TV belum dihubungkan ke stasiun',
            style: AppText.headline,
          ),
          const SizedBox(height: 12),
          Text(
            name.isEmpty
                ? 'Minta kasir memilih stasiun untuk TV ini.'
                : '$name — minta kasir memilih stasiun untuk TV ini.',
            style: AppText.body,
          ),
        ],
      ),
    );
  }
}
