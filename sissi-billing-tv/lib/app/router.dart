import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/pairing/views/screens/pairing_screen.dart';
import 'package:sissi_billing_tv/features/setup/views/screens/connect_screen.dart';
import 'package:sissi_billing_tv/features/setup/views/screens/setup_screen.dart';
import 'package:sissi_billing_tv/features/station/views/screens/station_screen.dart';
import 'package:sissi_billing_tv/features/system/controllers/system_controller.dart';
import 'package:sissi_billing_tv/features/system/views/screens/permission_screen.dart';
import 'package:sissi_billing_tv/features/system/views/screens/splash_screen.dart';

part 'router.g.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const permission = '/permission';
  static const connecting = '/connecting';
  static const setup = '/setup';
  static const pairing = '/pairing';
  static const station = '/station';

  static String forPhase(AppPhase phase) => switch (phase) {
    AppPhase.booting => splash,
    AppPhase.connecting => connecting,
    AppPhase.setup => setup,
    AppPhase.pairing => pairing,
    AppPhase.ready => station,
  };

  /// Langkah izin overlay mendahului semua fase lain sampai selesai.
  static String resolve(AppPhase phase, OverlayGate gate) => switch (gate) {
    OverlayGate.done => forPhase(phase),
    OverlayGate.checking => splash,
    _ => permission,
  };
}

/// Rute sepenuhnya mengikuti [AppPhase] dari DeviceController, didahului
/// langkah izin overlay ([OverlayGate]) saat pertama kali aplikasi dibuka.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  String current() => AppRoutes.resolve(
    ref.read(deviceControllerProvider).phase,
    ref.read(overlayPermissionProvider),
  );
  final target = ValueNotifier(current());
  ref
    ..listen(
      deviceControllerProvider.select((s) => s.phase),
      (_, _) => target.value = current(),
    )
    ..listen(overlayPermissionProvider, (_, _) => target.value = current());

  Page<void> fade(GoRouterState state, Widget child) => CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 450),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: target,
    redirect: (context, state) =>
        state.matchedLocation == target.value ? null : target.value,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (_, s) => fade(s, const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.permission,
        pageBuilder: (_, s) => fade(s, const PermissionScreen()),
      ),
      GoRoute(
        path: AppRoutes.connecting,
        pageBuilder: (_, s) => fade(s, const ConnectScreen()),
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
    target.dispose();
  });
  return router;
}
