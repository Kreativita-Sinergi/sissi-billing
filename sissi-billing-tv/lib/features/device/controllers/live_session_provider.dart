import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';

part 'live_session_provider.g.dart';

/// Detak satu detik untuk lapisan UI (rata ke awal detik). Tidak pernah
/// memicu pengambilan data ulang.
@Riverpod(keepAlive: true)
Stream<DateTime> ticker(Ref ref) async* {
  yield DateTime.now();
  while (true) {
    final now = DateTime.now();
    await Future<void>.delayed(Duration(milliseconds: 1000 - now.millisecond));
    yield DateTime.now();
  }
}

/// Sesi yang sedang tampil, dihitung ulang setiap detik dari potret server.
@riverpod
LiveSession? liveSession(Ref ref) {
  final now = ref.watch(tickerProvider).value ?? DateTime.now();
  final view = ref.watch(deviceControllerProvider);
  return LiveSession.from(view, now);
}

/// Jam dinding server sekarang (untuk jam di layar).
@riverpod
DateTime wallClock(Ref ref) {
  final now = ref.watch(tickerProvider).value ?? DateTime.now();
  final clock = ref.watch(deviceControllerProvider.select((s) => s.clock));
  return clock?.wallNow(now) ?? now;
}
