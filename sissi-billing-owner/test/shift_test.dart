import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/shift/shift_utils.dart';
import 'package:sissi_billing_owner/features/shift/shifts_page.dart';

import 'support/app_harness.dart';

final Map<String, dynamic> open = {
  ...((fixtures['GET /shifts/current'] as Map)['data'] as Map)
      .cast<String, dynamic>(),
  'cash_sales': 150000,
  'non_cash_sales': 50000,
  'transactions': 7,
  'by_method': {'cash': 150000, 'qris': 50000},
};

Map<String, dynamic> closed(String id, int diff) => {
  ...open,
  'id': id,
  'status': 'closed',
  'closing_cash': 500000 + diff,
  'difference': diff,
  'closed_by': 'Pemilik',
  'closed_at': '2026-12-16T23:10:00+07:00',
};

/// Tunggu toast hilang supaya tidak ada timer tersisa.
Future<void> finish(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 10));

void main() {
  for (final w in [340.0, 411.0]) {
    testWidgets('halaman & lembar shift muat di lebar $w', (tester) async {
      final n = w.toInt();
      await pumpPage(
        tester,
        const ShiftsPage(),
        size: Size(w, 1800),
        replies: {
          'GET /shifts/current': open,
          'GET /shifts': [open, closed('a', -5000), closed('b', 0)],
        },
      );
      // Shift yang masih terbuka tidak ikut riwayat.
      expect(find.byType(DiffPill), findsNWidgets(2));
      await screenshot(tester, 'shifts_$n');
      await tester.tap(find.byType(DiffPill).first);
      await settle(tester);
      expect(find.text('Kas kurang'), findsOneWidget);
      await screenshot(tester, 'shift_detail_$n');
      await tester.tap(find.byTooltip('Tutup'));
      await settle(tester);
      await tester.tap(find.text('Tutup shift'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, '495000');
      await settle(tester);
      expect(find.text('Selisih -Rp5.000 (kurang)'), findsOneWidget);
      await screenshot(tester, 'shift_close_$n');
    });
  }

  testWidgets('buka shift', (tester) async {
    final server = await pumpPage(
      tester,
      const ShiftsPage(),
      replies: {
        'GET /shifts/current': null,
        'GET /shifts': <Object>[],
        'POST /shifts/open': open,
      },
    );
    await screenshot(tester, 'shifts_none');
    await tester.tap(find.text('Buka shift'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, '200000');
    await tester.tap(find.text('Buka shift').last);
    await settle(tester);
    expect(server.calls.lastWhere((c) => c.key == 'POST /shifts/open').body, {
      'opening_cash': 200000,
      'note': '',
    });
    expect(find.text('Modal awal di laci'), findsNothing);
    await finish(tester);
  });

  testWidgets('tutup shift mengirim kas lalu mencetak', (tester) async {
    final native = <MethodCall>[];
    final server = await pumpPage(
      tester,
      const ShiftsPage(),
      size: const Size(411, 1400),
      replies: {
        'GET /shifts/current': open,
        'GET /shifts': <Object>[],
        'POST /shifts/close': closed('a', 0),
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('sissi_billing_owner/native'),
      (c) async {
        native.add(c);
        return null;
      },
    );
    await tester.tap(find.text('Tutup shift'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, '500000');
    await tester.tap(find.text('Tutup & cetak'));
    await settle(tester);
    expect(server.calls.lastWhere((c) => c.key == 'POST /shifts/close').body, {
      'closing_cash': 500000,
      'note': '',
    });
    expect(native.map((c) => c.method), ['printHtml']);
    await finish(tester);
  });

  test('CSV shift: satu kolom per judul', () {
    final rows = shiftsCsv([Shift.fromJson(closed('a', -5000))]);
    expect(rows[1].length, rows[0].length);
    expect(rows[1][rows[0].indexOf('Total penjualan')], 200000);
    expect(rows[1][rows[0].indexOf('Selisih')], -5000);
  });
}
