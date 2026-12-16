import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rentang tanggal lokal (keduanya termasuk).
typedef DayRange = ({DateTime from, DateTime to});

const months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// Satu bulan penuh ([month] 1–12, boleh lewat batas), dipotong sampai
/// [today].
DayRange monthRange(int year, int month, DateTime today) {
  final last = DateTime(year, month + 1, 0);
  final t = dayOf(today);
  return (from: DateTime(year, month), to: last.isAfter(t) ? t : last);
}

Map<String, DayRange> reportPresets(DateTime now) {
  final t = dayOf(now);
  DateTime back(int n) => DateTime(t.year, t.month, t.day - n);
  return {
    'Hari ini': (from: t, to: t),
    'Kemarin': (from: back(1), to: back(1)),
    '7 hari': (from: back(6), to: t),
    '30 hari': (from: back(29), to: t),
    'Bulan ini': (from: DateTime(t.year, t.month), to: t),
    'Bulan lalu': monthRange(t.year, t.month - 1, t),
  };
}

/// Rentang laporan bertahan selama aplikasi terbuka. Bawaan 7 hari.
final reportRangeProvider = NotifierProvider<ReportRange, DayRange>(
  ReportRange.new,
);

class ReportRange extends Notifier<DayRange> {
  @override
  DayRange build() => reportPresets(DateTime.now())['7 hari']!;

  DayRange get range => state;
  set range(DayRange r) => state = r;
}

Future<DayRange?> pickRange(BuildContext context, DayRange initial) async {
  final now = dayOf(DateTime.now());
  final r = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2024),
    lastDate: now,
    initialDateRange: DateTimeRange(
      start: initial.from,
      end: initial.to.isAfter(now) ? now : initial.to,
    ),
    helpText: 'Pilih rentang tanggal',
    saveText: 'Terapkan',
  );
  return r == null ? null : (from: dayOf(r.start), to: dayOf(r.end));
}
