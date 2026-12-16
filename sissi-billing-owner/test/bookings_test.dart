import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/bookings/booking_utils.dart';
import 'package:sissi_billing_owner/features/bookings/bookings_page.dart';

import 'support/app_harness.dart';

// Jam server di fixture tetap (16 Des 2026 ±19.31), dan halaman memakai jam
// server, jadi tes tidak bergantung tanggal hari ini.

Booking booking(
  String id,
  DateTime start, {
  int minutes = 60,
  String status = 'booked',
  String station = 's1',
}) => Booking(
  id: id,
  stationId: station,
  startAt: start,
  endAt: start.add(Duration(minutes: minutes)),
  createdAt: start,
  durationMinutes: minutes,
  status: status,
);

Map<String, dynamic> fixtureBooking(int i, [Map<String, Object?>? patch]) => {
  ...(((fixtures['GET /bookings'] as Map)['data'] as List)[i] as Map).cast(),
  ...?patch,
};

/// Tunggu toast hilang supaya tidak ada timer tersisa.
Future<void> finish(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 10));

void main() {
  for (final w in [340.0, 411.0]) {
    testWidgets('jadwal, form, dan rincian muat di lebar $w', (tester) async {
      final n = w.toInt();
      await pumpPage(
        tester,
        const BookingsPage(),
        size: Size(w, 1250),
        replies: {
          'GET /bookings': [
            fixtureBooking(0, {'package_name': 'Paket 2 Jam'}),
            fixtureBooking(1, {'member_id': 'm'}),
            fixtureBooking(1, {'id': 'x', 'status': 'cancelled'}),
          ],
        },
      );
      expect(find.text('2 menunggu · 0 sudah datang'), findsOneWidget);
      await screenshot(tester, 'bookings_$n');
      await tester.tap(find.text('Keluarga Pak Joko').last);
      await settle(tester);
      expect(find.text('Check-in & mulai'), findsOneWidget);
      await screenshot(tester, 'booking_detail_$n');
      await tester.tap(find.text('Ubah'));
      await settle(tester);
      expect(find.text('Ubah booking'), findsOneWidget);
      await screenshot(tester, 'booking_form_$n');
    });
  }

  testWidgets('booking baru mengirim isian yang dipilih', (tester) async {
    final server = await pumpPage(
      tester,
      const BookingsPage(),
      size: const Size(411, 1400),
      replies: {'POST /bookings': fixtureBooking(0)},
    );
    final st = fixtureStation((s) => s.name == 'TV 04');
    await tester.tap(find.byTooltip('Hari berikutnya'));
    await settle(tester);
    await tester.tap(find.text('Booking baru'));
    await settle(tester);
    await tester.tap(find.text('TV 04 · PS4'));
    await tester.tap(find.text('3 jam'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama pelanggan'),
      ' Sari ',
    );
    await settle(tester);
    await tester.tap(find.text('Simpan booking'));
    await settle(tester);
    final t = serverNow().toLocal();
    expect(server.calls.lastWhere((c) => c.key == 'POST /bookings').body, {
      'station_id': st.id,
      'customer_name': 'Sari',
      'phone': '',
      'start_at': DateTime(
        t.year,
        t.month,
        t.day + 1,
        19,
      ).toUtc().toIso8601String(),
      'duration_minutes': 180,
      'note': '',
    });
    expect(find.text('Simpan booking'), findsNothing);
    await finish(tester);
  });

  testWidgets('ketuk slot kosong mengisi stasiun & jam', (tester) async {
    await pumpPage(tester, const BookingsPage());
    await tester.tap(find.byTooltip('Hari berikutnya'));
    await settle(tester);
    final st = fixtureStation((s) => s.name == 'TV 06');
    final row = tester.getTopLeft(find.byKey(ValueKey('slot-${st.id}')));
    // Slot ke-2 (08.30), setelah jadwal digulir ke awal.
    await tester.tapAt(row + const Offset(50, 25));
    await settle(tester);
    expect(find.text('08:30'), findsOneWidget);
    expect(find.textContaining('TV 06 · Kam'), findsOneWidget);
  });

  testWidgets('check-in dan pembatalan', (tester) async {
    final raw = ((fixtures['GET /stations'] as Map)['data'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((s) => s['name'] == 'TV 04');
    final b = fixtureBooking(0);
    final server = await pumpPage(
      tester,
      const BookingsPage(),
      size: const Size(411, 1400),
      replies: {
        'POST /bookings/${b['id']}/checkin': raw,
        'POST /bookings/${b['id']}/cancel': b,
      },
    );
    Future<void> open() async {
      await tester.tap(find.text('Keluarga Pak Joko').last);
      await settle(tester);
    }

    await open();
    await tester.tap(find.text('Check-in & mulai'));
    await settle(tester);
    expect(server.calls.map((c) => c.key), contains(contains('/checkin')));
    await open();
    await tester.tap(find.text('Batalkan'));
    await settle(tester);
    expect(find.text('Slot TV 04 jadi kosong lagi.'), findsOneWidget);
    await tester.tap(find.text('Batalkan').last);
    await settle(tester);
    expect(server.calls.map((c) => c.key), contains(contains('/cancel')));
    await finish(tester);
  });

  test('hari booking mencakup dini hari esoknya sampai 02.00', () {
    final d = DateTime(2026, 3, 10);
    final r = bookingsForDay([
      booking('besok', DateTime(2026, 3, 11, 2)),
      booking('dini', DateTime(2026, 3, 11, 1, 30)),
      booking('pagi', DateTime(2026, 3, 10)),
      booking('kemarin', DateTime(2026, 3, 9, 23)),
    ], d);
    expect(r.map((b) => b.id), ['pagi', 'dini']);
  });

  test('slot berikutnya minimal 30 menit lagi', () {
    expect(nextSlot(DateTime(2026, 1, 1, 10)), DateTime(2026, 1, 1, 11));
    expect(nextSlot(DateTime(2026, 1, 1, 9, 40)), DateTime(2026, 1, 1, 10, 30));
    expect(nextSlot(DateTime(2026, 1, 1, 23, 10)), DateTime(2026, 1, 2));
  });

  test('bentrok hanya dengan booking aktif di stasiun yang sama', () {
    final t = DateTime(2026, 1, 1, 10);
    final all = [booking('a', t), booking('b', t, status: 'cancelled')];
    final late = t.add(const Duration(minutes: 30));
    expect(findOverlap(all, 's1', late, 60)?.id, 'a');
    expect(findOverlap(all, 's1', late, 60, excludeId: 'a'), isNull);
    expect(findOverlap(all, 's2', late, 60), isNull);
    expect(
      findOverlap(all, 's1', t.add(const Duration(hours: 1)), 60),
      isNull,
    );
  });
}
