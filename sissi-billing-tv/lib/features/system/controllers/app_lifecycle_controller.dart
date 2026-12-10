import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_lifecycle_controller.g.dart';

/// Status siklus hidup aplikasi (di depan / tertutup HDMI).
@Riverpod(keepAlive: true)
class AppLifecycleController extends _$AppLifecycleController {
  @override
  AppLifecycleState build() {
    final listener = AppLifecycleListener(
      onStateChange: (value) => state = value,
    );
    ref.onDispose(listener.dispose);
    return WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
  }

  bool get isForeground => state == AppLifecycleState.resumed;
}
