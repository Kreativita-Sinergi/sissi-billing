import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/features/pos/pos_page.dart';

import 'support/app_harness.dart';

String _id(String name) =>
    (((fixtures['GET /products'] as Map)['data'] as List).firstWhere(
              (p) => (p as Map)['name'] == name,
            )
            as Map)['id']
        as String;

void main() {
  testWidgets('jual dua produk: isi POST tepat, keranjang dikosongkan', (
    tester,
  ) async {
    // Bunyi lunas: plugin audio tidak ada di lingkungan tes.
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    final trx =
        ((fixtures['GET /transactions'] as Map)['data'] as List).first as Map;
    final server = await pumpPage(
      tester,
      const PosPage(),
      replies: {
        'POST /transactions/sale': {...trx, 'total': 26000},
      },
    );
    await tester.tap(find.text('Indomie Goreng'));
    await tester.pump();
    await tester.tap(find.text('Indomie Goreng'));
    await tester.pump();
    await tester.tap(find.text('Indomie Kuah Telur'));
    await settle(tester);
    await screenshot(tester, 'pos');

    await tester.tap(find.textContaining('lihat pesanan'));
    await settle(tester);
    await screenshot(tester, 'pos_cart');
    await tester.enterText(find.byType(TextField).last, ' Budi ');
    await tester.tap(find.text('Bayar Rp26.000'));
    await settle(tester);
    await screenshot(tester, 'pos_payment');
    await tester.tap(find.text('Uang pas'));
    await tester.pump();
    await tester.tap(find.text('Terima Rp26.000'));
    await settle(tester);
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.textContaining('lihat pesanan'), findsNothing);

    final sale = server.calls.singleWhere(
      (c) => c.key == 'POST /transactions/sale',
    );
    expect(sale.body, {
      'items': [
        {'product_id': _id('Indomie Goreng'), 'qty': 2},
        {'product_id': _id('Indomie Kuah Telur'), 'qty': 1},
      ],
      'customer_name': 'Budi',
      'discount': 0,
      'payment_method': 'cash',
      'paid': 26000,
    });
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('kategori & cari menyaring; muat di layar 340', (tester) async {
    await pumpPage(tester, const PosPage(), size: const Size(340, 740));
    await tester.tap(find.text('Snack'));
    await settle(tester);
    expect(find.text('Chitato'), findsOneWidget);
    expect(find.text('Indomie Goreng'), findsNothing);
    await tester.tap(find.text('Chitato'));
    await settle(tester);
    await screenshot(tester, 'pos_340');
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await settle(tester);
    expect(find.text('Produk tidak ditemukan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
