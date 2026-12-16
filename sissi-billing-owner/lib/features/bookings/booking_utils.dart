import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

// Jadwal ditampilkan dari jam 08:00 sampai 02:00 esok hari.
const firstHour = 8;
const scheduleHours = 18;

const durationChoices = [60, 120, 180, 240, 360];

String bookingStatusLabel(String s) => switch (s) {
  'booked' => 'Dipesan',
  'checked_in' => 'Sudah datang',
  'cancelled' => 'Dibatalkan',
  'no_show' => 'Tidak datang',
  _ => s,
};

Tone bookingTone(String s) => switch (s) {
  'booked' => Tone.primary,
  'checked_in' => Tone.success,
  _ => Tone.neutral,
};

extension BookingX on Booking {
  bool get isActive => status == 'booked';

  /// Batal / tidak datang: slotnya kosong lagi.
  bool get isReleased => status == 'cancelled' || status == 'no_show';
}

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Sepanjang [date] ditambah dini hari esoknya sampai jam 02:00, supaya booking
/// tengah malam tidak hilang dari daftar.
List<Booking> bookingsForDay(List<Booking> all, DateTime date) {
  final from = startOfDay(date);
  final to = DateTime(
    date.year,
    date.month,
    date.day + 1,
    firstHour + scheduleHours - 24,
  );
  return all
      .where((b) => !b.startAt.isBefore(from) && b.startAt.isBefore(to))
      .toList()
    ..sort((a, b) => a.startAt.compareTo(b.startAt));
}

/// Setengah jam berikutnya yang masih bisa dipesan (minimal 30 menit lagi).
DateTime nextSlot(DateTime now) {
  final n = now.toLocal().add(const Duration(minutes: 30));
  return DateTime(n.year, n.month, n.day, n.hour, n.minute < 30 ? 30 : 60);
}

/// Booking aktif lain di stasiun yang sama yang waktunya bertumpuk.
Booking? findOverlap(
  List<Booking> all,
  String stationId,
  DateTime start,
  int minutes, {
  String? excludeId,
}) {
  final end = start.add(Duration(minutes: minutes));
  return all
      .where(
        (b) =>
            b.id != excludeId &&
            b.stationId == stationId &&
            b.isActive &&
            b.startAt.isBefore(end) &&
            b.endAt.isAfter(start),
      )
      .firstOrNull;
}

/// Perkiraan akhir sesi yang sedang berjalan (argo dianggap +30 menit).
DateTime sessionEnd(PlaySession s, DateTime now) => now.add(
  s.isPackage
      ? Duration(seconds: s.liveRemaining(now) ?? 0)
      : const Duration(minutes: 30),
);

/// Booking satu tanggal (kunci YYYY-MM-DD). `to` di server inklusif, jadi dua
/// hari diambil lalu disaring.
final bookingsProvider = FutureProvider.autoDispose
    .family<List<Booking>, String>((ref, day) async {
      ref
        ..cacheFor()
        ..watch(refreshSignal('bookings'));
      final date = DateTime.parse(day);
      final all = await ref
          .watch(apiProvider)
          .list(
            '/bookings',
            Booking.fromJson,
            params: {'from': day, 'to': Fmt.isoDate(addDays(date, 1))},
          );
      return bookingsForDay(all, date);
    });

/// Stasiun aktif yang boleh diatur akun ini.
final bookableStationsProvider = Provider.autoDispose<List<Station>>((ref) {
  final user = ref.watch(authProvider.select((s) => s.user));
  final settings = ref.watch(settingsProvider).value;
  return ref
      .watch(realtimeProvider)
      .sorted
      .where((s) => s.isActive && stationAllowed(s.kind, user, settings))
      .toList();
});
