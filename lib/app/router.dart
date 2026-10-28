import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/pairing/views/screens/pairing_screen.dart';
import 'package:sissi_billing_tv/features/setup/views/screens/setup_screen.dart';
import 'package:sissi_billing_tv/features/station/views/screens/station_screen.dart';
import 'package:sissi_billing_tv/features/system/views/screens/splash_screen.dart';

part 'router.g.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const setup = '/setup';
  static const pairing = '/pairing';
  static const station = '/station';

  static String forPhase(AppPhase phase) => switch (phase) {
    AppPhase.booting => splash,
    AppPhase.setup => setup,
    AppPhase.pairing => pairing,
    AppPhase.ready => station,
  };
}

/// Rute sepenuhnya mengikuti [AppPhase] dari DeviceController.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final phase = ValueNotifier(ref.read(deviceControllerProvider).phase);
  ref.listen(
    deviceControllerProvider.select((s) => s.phase),
    (_, next) => phase.value = next,
  );

  Page<void> fade(GoRouterState state, Widget child) => CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 450),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: phase,
    redirect: (context, state) {
      final target = AppRoutes.forPhase(phase.value);
      return state.matchedLocation == target ? null : target;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (_, s) => fade(s, const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.setup,
        pageBuilder: (_, s) => fade(s, const SetupScreen()),
      ),
      GoRoute(
        path: AppRoutes.pairing,
        pageBuilder: (_, s) => fade(s, const PairingScreen()),
      ),
      GoRoute(
        path: AppRoutes.station,
        pageBuilder: (_, s) => fade(s, const StationScreen()),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    phase.dispose();
  });
  return router;
}
