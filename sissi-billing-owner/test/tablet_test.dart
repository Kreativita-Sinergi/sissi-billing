import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/features/bookings/bookings_page.dart';
import 'package:sissi_billing_owner/features/catalog/products_page.dart';
import 'package:sissi_billing_owner/features/catalog/stations_pricing_page.dart';
import 'package:sissi_billing_owner/features/dashboard/dashboard_page.dart';
import 'package:sissi_billing_owner/features/devices/devices_page.dart';
import 'package:sissi_billing_owner/features/members/members_page.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_page.dart';
import 'package:sissi_billing_owner/features/pos/pos_page.dart';
import 'package:sissi_billing_owner/features/pos/product_tile.dart';
import 'package:sissi_billing_owner/features/reports/reports_page.dart';
import 'package:sissi_billing_owner/features/settings/settings_page.dart';
import 'package:sissi_billing_owner/features/settings/users_page.dart';
import 'package:sissi_billing_owner/features/shell/app_shell.dart';
import 'package:sissi_billing_owner/features/shell/side_menu.dart';
import 'package:sissi_billing_owner/features/shift/shifts_page.dart';
import 'package:sissi_billing_owner/features/transactions/transactions_page.dart';

import 'support/app_harness.dart';

const _pages = <String, Widget>{
  '/': DashboardPage(),
  '/monitor': MonitorPage(),
  '/booking': BookingsPage(),
  '/pos': PosPage(),
  '/transaksi': TransactionsPage(),
  '/shift': ShiftsPage(),
  '/member': MembersPage(),
  '/stasiun': StationsPricingPage(),
  '/produk': ProductsPage(),
  '/perangkat': DevicesPage(),
  '/laporan': ReportsPage(),
  '/pengguna': UsersPage(),
  '/pengaturan': SettingsPage(),
};

void main() {
  for (final (name, size) in const [
    ('mendatar', Size(1280, 800)),
    ('tegak', Size(800, 1280)),
    ('kecil', Size(960, 600)),
  ]) {
    for (final e in _pages.entries) {
      testWidgets('tablet $name: ${e.key}', (tester) async {
        await pumpPage(
          tester,
          AppShell(path: e.key, child: e.value),
          size: size,
        );
        // Menu ada di samping, bukan di bawah.
        expect(find.byType(SideMenu), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await screenshot(
          tester,
          'tablet_${name}_${e.key == '/' ? 'beranda' : e.key.substring(1)}',
        );
      });
    }
  }

  testWidgets('HP tetap memakai menu bawah', (tester) async {
    await pumpPage(tester, const AppShell(path: '/pos', child: PosPage()));
    expect(find.byType(SideMenu), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('kasir F&B tablet: pesanan tampil di panel kanan', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const AppShell(path: '/pos', child: PosPage()),
      size: const Size(1280, 800),
    );
    expect(find.text('Belum ada item'), findsOneWidget);
    await tester.tap(find.byType(ProductTile).first);
    await settle(tester);
    expect(find.text('Belum ada item'), findsNothing);
    expect(find.text('1 item'), findsOneWidget);
    await screenshot(tester, 'tablet_pos_isi');
    await tester.tap(find.text('Bayar'));
    await settle(tester);
    expect(find.byType(Dialog), findsOneWidget);
    await screenshot(tester, 'tablet_pos_bayar');
  });
}
