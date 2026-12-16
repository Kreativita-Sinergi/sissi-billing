import 'package:intl/intl.dart';

/// Format angka, uang, durasi, dan tanggal (bahasa Indonesia). Padanan
/// `lib/format.ts` di web. Semua waktu ditampilkan dalam jam lokal HP.
abstract final class Fmt {
  static final _number = NumberFormat.decimalPattern('id_ID');

  static String number(num v) => _number.format(v);

  /// Rp15.000 · -Rp15.000
  static String rupiah(num v) => '${v < 0 ? '-' : ''}Rp${number(v.abs())}';

  static String _trim(double v) {
    final s = v.toStringAsFixed(v >= 100 ? 0 : 1).replaceAll('.', ',');
    return s.endsWith(',0') ? s.substring(0, s.length - 2) : s;
  }

  /// Rp1,2jt · Rp850rb — untuk sumbu grafik dan kartu kecil.
  static String rupiahCompact(num value) {
    final v = value.abs();
    final sign = value < 0 ? '-' : '';
    if (v >= 1e9) return '${sign}Rp${_trim(v / 1e9)}M';
    if (v >= 1e6) return '${sign}Rp${_trim(v / 1e6)}jt';
    if (v >= 1e3) return '${sign}Rp${_trim(v / 1e3)}rb';
    return '${sign}Rp${v.truncate()}';
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');

  /// 01:05:09
  static String clock(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    return '${_pad(s ~/ 3600)}:${_pad(s % 3600 ~/ 60)}:${_pad(s % 60)}';
  }

  /// 2 jam 15 mnt · 45 mnt
  static String duration(num seconds) {
    final total = (seconds / 60).round();
    final h = total ~/ 60;
    final m = total % 60;
    if (h > 0 && m > 0) return '$h jam $m mnt';
    return h > 0 ? '$h jam' : '$m mnt';
  }

  static String minutes(num m) => duration(m * 60);
  static String hours(num seconds) => '${_trim(seconds / 3600)} jam';

  static String _d(String pattern, DateTime t) =>
      DateFormat(pattern, 'id_ID').format(t.toLocal());

  static String time(DateTime t) => _d('HH:mm', t);
  static String date(DateTime t) => _d('d MMM y', t);
  static String dateTime(DateTime t) => '${date(t)} · ${time(t)}';
  static String dayLong(DateTime t) => _d('EEEE, d MMMM y', t);
  static String dayShort(DateTime t) => _d('EEE, d/M', t);

  /// YYYY-MM-DD menurut jam lokal (untuk query `from`/`to`).
  static String isoDate(DateTime t) => DateFormat('yyyy-MM-dd').format(t);

  static String ago(DateTime t) {
    final diff = DateTime.now().difference(t).inSeconds;
    if (diff < 45) return 'baru saja';
    if (diff < 3600) return '${diff < 60 ? 1 : diff ~/ 60} mnt lalu';
    if (diff < 86400) return '${diff ~/ 3600} jam lalu';
    if (diff < 7 * 86400) return '${diff ~/ 86400} hari lalu';
    return date(t);
  }

  static String paymentMethod(String m) => switch (m) {
    'cash' => 'Tunai',
    'qris' => 'QRIS',
    'transfer' => 'Transfer',
    'debit' => 'Kartu Debit',
    'balance' => 'Saldo Member',
    _ => m,
  };
}
