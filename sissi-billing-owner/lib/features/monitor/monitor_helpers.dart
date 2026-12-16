import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';

/// Harga durasi bebas: tarif per jam × menit, dibulatkan ke atas per Rp100
/// (sama dengan server).
int priceFor(int minutes, int pricePerHour) =>
    ((pricePerHour * minutes / 60).ceil() / 100).ceil() * 100;

const monitorFilters = {
  'all': 'Semua',
  'running': 'Sedang main',
  'paused': 'Dijeda',
  'ended': 'Waktu habis',
  'idle': 'Kosong',
};

bool matchesFilter(Station s, String f) =>
    f == 'all' || s.status == f || (f == 'idle' && s.status == 'maintenance');

extension MonitorStation on Station {
  /// Happy hour / tarif malam sedang berlaku.
  bool get hasSpecialRate => activeRateName.isNotEmpty;

  /// Booking berikutnya ditampilkan bila mulai dalam 4 jam ke depan.
  bool bookingSoon(DateTime now) =>
      nextBooking != null &&
      nextBooking!.startAt.difference(now) < const Duration(hours: 4);

  Color get statusColor => switch (status) {
    'running' => AppColors.success,
    'paused' => AppColors.warning,
    'ended' => AppColors.danger,
    'maintenance' => AppColors.muted,
    _ => AppColors.primary,
  };

  /// Keadaan stasiun kosong: siap hanya bila perangkatnya tersambung.
  ({String label, IconData icon, bool ready, bool offline}) get idleState {
    final noun = deviceNoun(kind);
    if (status == 'maintenance') {
      return (
        label: 'Sedang perawatan',
        icon: Icons.build_outlined,
        ready: false,
        offline: false,
      );
    }
    if (device == null) {
      return (
        label: 'Belum ada $noun',
        icon: Icons.link_off_rounded,
        ready: false,
        offline: false,
      );
    }
    if (!device!.online) {
      return (
        label: '$noun offline',
        icon: Icons.wifi_off_rounded,
        ready: false,
        offline: true,
      );
    }
    return (
      label: isPc ? 'Siap dipakai' : 'Siap dimainkan',
      icon: isPc ? Icons.computer_rounded : Icons.sports_esports_outlined,
      ready: true,
      offline: false,
    );
  }
}

String comboText(RentalPackage p) =>
    p.items.map((it) => '${it.qty}× ${it.productName}').join(', ');

int orderCount(PlaySession s) => s.orders.fold(0, (a, o) => a + o.qty);
