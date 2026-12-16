import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/features/shell/menu_page.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets('menu pemilik memuat semua halaman kelola', (tester) async {
    await pumpPage(tester, const MenuPage());
    await screenshot(tester, 'menu');
    expect(find.text('Booking'), findsOneWidget);
    expect(find.text('Stasiun & Tarif'), findsOneWidget);
  });

  testWidgets('kasir tidak melihat menu khusus pemilik', (tester) async {
    await pumpPage(tester, const MenuPage(), role: 'kasir');
    expect(find.text('Pengguna'), findsNothing);
    expect(find.text('Laporan'), findsNothing);
  });
}
