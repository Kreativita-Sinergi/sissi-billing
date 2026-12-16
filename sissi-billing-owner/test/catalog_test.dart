import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/features/catalog/products_page.dart';
import 'package:sissi_billing_owner/features/catalog/stations_pricing_page.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';

import 'support/app_harness.dart';

const _narrow = Size(340, 700);

Finder _input(String label) => find.descendant(
  of: find.widgetWithText(Field, label),
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Isian yang baru difokus masih menggulir lembarnya.
  await settle(tester);
  await tester.ensureVisible(f.first);
  await tester.pump();
  await tester.tap(f.first);
  await settle(tester);
}

List<dynamic> _data(String key) => (fixtures[key] as Map)['data'] as List;

void main() {
  test('tagihan, jam, dan hari sama dengan web', () {
    expect(simulateBill(8000, 30, 5, 10), 4000);
    expect(simulateBill(8000, 30, 5, 47), 6700);
    expect(simulateBill(8000, 30, 5, 60), 8000);
    expect(simulateBill(8000, 30, 0, 61), 8200);
    expect(round500(8000 * .7), 5500);
    expect(hhmm(1439), '23:59');
    expect(ruleDaysLabel([5, 4, 3, 2, 1]), 'Senin–Jumat');
    expect(ruleDaysLabel([7, 6]), 'Akhir pekan');
    expect(ruleDaysLabel([1, 3]), 'Sen, Rab');
  });

  testWidgets('tambah produk: validasi lalu POST /products', (tester) async {
    final server = await pumpPage(
      tester,
      const ProductsPage(),
      replies: {'POST /products': <String, dynamic>{}},
    );
    await screenshot(tester, 'products');
    await _tap(tester, find.text('Tambah produk'));
    await _tap(tester, find.text('Simpan'));
    expect(find.text('Nama produk wajib diisi.'), findsOneWidget);
    await tester.enterText(_input('Nama'), ' Es Teh ');
    await tester.enterText(_input('Harga'), '4000');
    await tester.enterText(_input('Stok saat ini'), '12');
    await settle(tester);
    await _tap(
      tester,
      find.descendant(
        of: find.widgetWithText(Field, 'Kategori'),
        matching: find.text('Minuman'),
      ),
    );
    await screenshot(tester, 'product_sheet');
    await _tap(tester, find.text('Simpan'));
    final post = server.calls.singleWhere((c) => c.key == 'POST /products');
    expect(post.body, {
      'name': 'Es Teh',
      'category': 'Minuman',
      'price': 4000,
      'stock': 12,
      'is_active': true,
    });
    expect(find.text('Produk baru'), findsNothing);
    expect(
      server.calls.where((c) => c.key == 'GET /products').length,
      2,
      reason: 'daftar dimuat ulang',
    );
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('kasir hanya melihat stasiun & produk', (tester) async {
    await pumpPage(tester, const StationsPricingPage(), role: 'cashier');
    expect(find.text('Tambah stasiun'), findsNothing);
    expect(find.textContaining('Mode lihat saja'), findsOneWidget);
    await _tap(tester, find.text('TV 01'));
    expect(find.text('Ubah TV 01'), findsNothing);
  });

  testWidgets('stasiun baru dengan smart plug', (tester) async {
    final server = await pumpPage(
      tester,
      const StationsPricingPage(),
      replies: {'POST /stations': <String, dynamic>{}},
    );
    await screenshot(tester, 'stations');
    await _tap(tester, find.text('Tambah stasiun'));
    await tester.enterText(_input('Kode'), 'tv09');
    await tester.enterText(_input('Nama'), 'TV 09');
    await _tap(tester, find.text('Kontrol Daya / IoT (Smart Plug & TV)'));
    await screenshot(tester, 'station_sheet');
    await _tap(tester, find.text('Simpan'));
    expect(
      find.text('URL endpoint IoT wajib diisi untuk provider ini.'),
      findsOneWidget,
    );
    await tester.enterText(
      _input('URL Endpoint Smart Plug / Bridge'),
      'http://192.168.1.50',
    );
    await _tap(tester, find.text('Simpan'));
    final ps4 =
        _data(
              'GET /rate-plans',
            ).firstWhere((p) => (p as Map)['console_type'] == 'PS4')
            as Map;
    expect(server.calls.singleWhere((c) => c.key == 'POST /stations').body, {
      'code': 'TV09',
      'name': 'TV 09',
      'kind': 'console',
      'console_type': 'PS4',
      'rate_plan_id': ps4['id'],
      'sort_order': _data('GET /stations').length + 1,
      'is_active': true,
      'note': '',
      'iot_enabled': true,
      'iot_provider': 'tasmota',
      'iot_endpoint': 'http://192.168.1.50',
      'iot_device_id': '',
      'iot_auto_on': true,
      'iot_auto_off': true,
      'iot_off_delay_sec': 15,
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('tarif khusus dari preset malam', (tester) async {
    final plan = RatePlan.fromJson(
      _data('GET /rate-plans').first as Map<String, dynamic>,
    );
    final path = '/rate-plans/${plan.id}/rules';
    final server = await pumpPage(
      tester,
      const StationsPricingPage(),
      replies: {'POST $path': <String, dynamic>{}},
      size: _narrow,
    );
    await _tap(tester, find.text('Tarif per jam'));
    await screenshot(tester, 'plans_340');
    await _tap(tester, find.text('Tambah'));
    await _tap(tester, find.text('Tarif malam (22–02)'));
    expect(find.text('Melewati tengah malam'), findsOneWidget);
    await _tap(tester, find.text('Min'));
    await screenshot(tester, 'rule_sheet_340');
    await _tap(tester, find.text('Simpan'));
    expect(server.calls.singleWhere((c) => c.key == 'POST $path').body, {
      'name': 'Tarif Malam',
      'days': [1, 2, 3, 4, 5, 6],
      'start_minute': 1320,
      'end_minute': 120,
      'price_per_hour': round500(plan.pricePerHour * 1.25),
      'is_active': true,
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('ubah tarif: simulasi ikut harga', (tester) async {
    await pumpPage(tester, const StationsPricingPage(), size: _narrow);
    await _tap(tester, find.text('Tarif per jam'));
    await _tap(tester, find.text('Reguler PS4'));
    await tester.enterText(_input('Harga per jam'), '10000');
    await settle(tester);
    expect(find.text('Rp5.000'), findsWidgets);
    await screenshot(tester, 'plan_sheet_340');
  });

  testWidgets('paket kombo', (tester) async {
    final server = await pumpPage(
      tester,
      const StationsPricingPage(),
      replies: {'POST /packages': <String, dynamic>{}},
      size: _narrow,
    );
    await _tap(tester, find.text('Paket waktu'));
    await screenshot(tester, 'packages_340');
    await _tap(tester, find.text('Tambah paket'));
    await tester.enterText(_input('Nama paket'), 'Main + Mie');
    await _tap(tester, find.text('Tambah'));
    await _tap(tester, find.text('Tambah'));
    await screenshot(tester, 'package_sheet_340');
    await _tap(tester, find.text('Simpan'));
    final product = _data('GET /products').first as Map;
    expect(server.calls.singleWhere((c) => c.key == 'POST /packages').body, {
      'name': 'Main + Mie',
      'console_type': '',
      'duration_minutes': 60,
      'price': 10000,
      'is_active': true,
      'items': [
        {'product_id': product['id'], 'qty': 2},
      ],
      'available_days': <int>[],
      'available_start': 0,
      'available_end': 0,
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('paket hanya pada hari & jam tertentu', (tester) async {
    final server = await pumpPage(
      tester,
      const StationsPricingPage(),
      replies: {'POST /packages': <String, dynamic>{}},
      size: _narrow,
    );
    await _tap(tester, find.text('Paket waktu'));
    await _tap(tester, find.text('Tambah paket'));
    await tester.enterText(_input('Nama paket'), 'Paket Pagi');
    await _tap(tester, find.text('Hanya pada hari & jam tertentu'));
    await _tap(tester, find.text('Sab'));
    await screenshot(tester, 'package_window_340');
    await _tap(tester, find.text('Simpan'));
    final body =
        server.calls.singleWhere((c) => c.key == 'POST /packages').body! as Map;
    expect(body['available_days'], [1, 2, 3, 4, 5, 6]);
    expect(body['available_start'], 510);
    expect(body['available_end'], 690);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('layar sempit tidak meluap', (tester) async {
    await pumpPage(tester, const ProductsPage(), size: _narrow);
    await screenshot(tester, 'products_340');
    await _tap(tester, find.text('Tambah produk'));
    expect(find.text('Produk baru'), findsOneWidget);
  });

  testWidgets('stasiun yang sedang main tidak bisa dihapus', (tester) async {
    await pumpPage(tester, const StationsPricingPage(), size: _narrow);
    await _tap(tester, find.text('TV 01'));
    expect(find.text('Sedang dipakai'), findsOneWidget);
    await _tap(tester, find.text('Kontrol Daya / IoT (Smart Plug & TV)'));
    await screenshot(tester, 'station_edit_340');
  });
}
