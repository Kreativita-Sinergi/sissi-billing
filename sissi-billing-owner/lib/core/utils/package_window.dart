import 'package:sissi_billing_owner/core/models/models.dart';

// Hari & jam berlaku paket — aturannya sama dengan server
// (service/package_window.go) dan web: yang dibatasi adalah jam MULAI main.

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String _clock(int m) =>
    '${(m ~/ 60 % 24).toString().padLeft(2, '0')}.${(m % 60).toString().padLeft(2, '0')}';

/// "Senin–Jumat 08.30–11.30"; kosong bila [days] kosong (selalu berlaku).
String windowLabel(Iterable<int> days, int start, int end) {
  final d = [...days]..sort();
  if (d.isEmpty) return '';
  final label = d.length == 7
      ? 'Setiap hari'
      : d.length > 2 && d.last - d.first == d.length - 1
      ? '${_days[d.first - 1]}–${_days[d.last - 1]}'
      : d.map((i) => _days[i - 1]).join(', ');
  return start == end ? label : '$label ${_clock(start)}–${_clock(end)}';
}

extension PackageWindow on RentalPackage {
  bool get hasWindow => availableDays.isNotEmpty;
  String get window => windowLabel(availableDays, availableStart, availableEnd);

  /// Boleh dimulai pada [at]? Dihitung di zona waktu rental, bukan zona HP.
  bool isOpenAt(DateTime at) {
    if (!hasWindow) return true;
    final local = at.toUtc().add(Duration(minutes: utcOffsetMinutes));
    final minute = local.hour * 60 + local.minute;
    final day = local.weekday;
    if (availableEnd > availableStart) {
      return availableDays.contains(day) &&
          minute >= availableStart &&
          minute < availableEnd;
    }
    // Melewati tengah malam: bagian setelah 00.00 mengikuti hari sebelumnya.
    final prev = day == 1 ? 7 : day - 1;
    return (availableDays.contains(day) && minute >= availableStart) ||
        (availableDays.contains(prev) && minute < availableEnd);
  }
}
