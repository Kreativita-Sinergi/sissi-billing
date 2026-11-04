import 'package:intl/intl.dart';

final _rupiah = NumberFormat.decimalPattern('id_ID');

/// `45000` → `Rp 45.000`.
String formatRupiah(num amount) => 'Rp ${_rupiah.format(amount)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// Detik → `HH:MM:SS` (jam bisa lebih dari 24).
String formatHms(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  return '${_two(s ~/ 3600)}:${_two(s % 3600 ~/ 60)}:${_two(s % 60)}';
}

/// Detik → `MM:SS`, atau `HH:MM:SS` bila ≥ 1 jam.
String formatCountdown(int totalSeconds) {
  final hms = formatHms(totalSeconds);
  return totalSeconds >= 3600 ? hms : hms.substring(3);
}

/// Jam dinding `HH:mm`.
String formatClock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// `Rabu, 28 Oktober 2026`.
String formatLongDate(DateTime t) =>
    DateFormat('EEEE, d MMMM y', 'id_ID').format(t);

/// Menit → `1 jam 30 menit`, `45 menit`, `6 jam`.
String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m menit';
  if (m == 0) return '$h jam';
  return '$h jam $m menit';
}
