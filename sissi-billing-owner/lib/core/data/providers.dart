import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';

// Data bersama (padanan `api/hooks.ts`). Muat ulang dengan `ref.invalidate`;
// event realtime juga membatalkannya (lihat `realtime_bridge.dart`). Fitur
// boleh menambah provider sendiri di foldernya.

extension CacheFor on Ref {
  /// Simpan hasil sebentar setelah halaman ditutup, supaya pindah menu tidak
  /// selalu menampilkan layar memuat.
  void cacheFor([Duration d = const Duration(minutes: 5)]) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(d, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
  }
}

final FutureProvider<Settings> settingsProvider =
    FutureProvider.autoDispose<Settings>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).get('/settings', Settings.fromJson);
    });

/// Gambar QRIS rental (data URL, '' = belum ada).
final FutureProvider<Qris> qrisProvider = FutureProvider.autoDispose<Qris>((
  ref,
) {
  ref.cacheFor();
  return ref.watch(apiProvider).get('/settings/qris', Qris.fromJson);
});

/// Background layar TV (pilihan, gambar upload, daftar gambar bawaan).
final FutureProvider<TvBackground> tvBackgroundProvider =
    FutureProvider.autoDispose<TvBackground>((ref) {
      ref.cacheFor();
      return ref
          .watch(apiProvider)
          .get('/settings/tv-background', TvBackground.fromJson);
    });

/// Shift terbuka (null bila laci kas belum dibuka).
final FutureProvider<Shift?> currentShiftProvider =
    FutureProvider.autoDispose<Shift?>((ref) {
      ref.cacheFor();
      return ref
          .watch(apiProvider)
          .getOrNull('/shifts/current', Shift.fromJson);
    });

final FutureProvider<List<RentalPackage>> packagesProvider =
    FutureProvider.autoDispose<List<RentalPackage>>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).list('/packages', RentalPackage.fromJson);
    });

final FutureProvider<List<Product>> productsProvider =
    FutureProvider.autoDispose<List<Product>>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).list('/products', Product.fromJson);
    });

final FutureProvider<List<RatePlan>> ratePlansProvider =
    FutureProvider.autoDispose<List<RatePlan>>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).list('/rate-plans', RatePlan.fromJson);
    });

final FutureProvider<List<Device>> devicesProvider =
    FutureProvider.autoDispose<List<Device>>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).list('/devices', Device.fromJson);
    });

/// Semua member (pencarian dilakukan di HP).
final FutureProvider<List<Member>> membersProvider =
    FutureProvider.autoDispose<List<Member>>((ref) {
      ref.cacheFor();
      return ref.watch(apiProvider).list('/members', Member.fromJson);
    });

final FutureProvider<List<Outage>> outagesProvider =
    FutureProvider.autoDispose<List<Outage>>((ref) {
      final timer = Timer(const Duration(seconds: 30), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      if (ref.watch(authProvider.select((s) => s.isMirror))) return const [];
      return ref.watch(apiProvider).list('/outages', Outage.fromJson);
    });

/// Dibatalkan setiap kali ada event realtime yang cocok. Provider milik fitur
/// yang perlu ikut dimuat ulang cukup `ref.watch(refreshSignal('bookings'))`.
/// Kunci: transactions, dashboard, shifts, bookings, members, calls, devices.
final refreshSignal = NotifierProvider.family<RefreshSignal, int, String>(
  RefreshSignal.new,
);

class RefreshSignal extends Notifier<int> {
  RefreshSignal(this.key);
  final String key;

  @override
  int build() => 0;
  void bump() => state++;
}
