import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/dashboard/dashboard_page.dart';
import 'package:sissi_billing_owner/features/reports/charts.dart';
import 'package:sissi_billing_owner/features/reports/report_export.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';
import 'package:sissi_billing_owner/features/reports/reports_page.dart';

import 'support/app_harness.dart';

void main() {
  for (final w in [340.0, 411.0, 800.0]) {
    testWidgets('beranda & laporan muat di lebar $w', (tester) async {
      await pumpPage(tester, const DashboardPage(), size: Size(w, 5200));
      expect(find.text('Pendapatan hari ini'), findsOneWidget);
      await screenshot(tester, 'dashboard_${w.toInt()}');
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester, const ReportsPage(), size: Size(w, 6000));
      expect(find.text('Total pendapatan'), findsOneWidget);
      expect(find.text('Rekap bulanan'), findsOneWidget);
      await screenshot(tester, 'reports_${w.toInt()}');
    });
  }

  testWidgets('ganti rentang laporan mengirim from/to', (tester) async {
    final server = await pumpPage(tester, const ReportsPage());
    await tester.tap(find.text('Hari ini'));
    await settle(tester);
    final q = server.calls.lastWhere((c) => c.key == 'GET /reports').query;
    expect(q['from'], q['to']);
  });

  testWidgets('kasir tidak melihat ringkasan cabang', (tester) async {
    final server = await pumpPage(tester, const DashboardPage(), role: 'kasir');
    expect(server.calls.any((c) => c.key == 'GET /branches/summary'), isFalse);
  });

  test('rentang bulan: dipotong hari ini, bulan lalu lewat tahun baru', () {
    final now = DateTime(2026, 1, 10, 15);
    final p = reportPresets(now);
    expect(p['Bulan lalu'], (
      from: DateTime(2025, 12),
      to: DateTime(2025, 12, 31),
    ));
    expect(p['Bulan ini'], (from: DateTime(2026), to: DateTime(2026, 1, 10)));
    expect(p['7 hari']!.from, DateTime(2026, 1, 4));
  });

  test('batas sumbu bulat', () {
    expect(niceMax(0), 1000);
    expect(niceMax(850000), 1000000);
    expect(niceMax(100), 200);
  });

  test('CSV laporan memuat ringkasan dan rincian', () {
    final r = Report.fromJson(
      ((fixtures['GET /reports'] as Map)['data'] as Map).cast(),
    );
    final csv = reportCsv(r);
    expect(csv[1], ['Pendapatan', r.revenue]);
    expect(
      csv.where((l) => l.length == 1).map((l) => l.single),
      contains('Metode bayar'),
    );
  });
}
