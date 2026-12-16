import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/transactions/csv.dart';
import 'package:sissi_billing_owner/features/transactions/transactions.dart';
import 'package:sissi_billing_owner/features/transactions/transactions_page.dart';

import 'support/app_harness.dart';

final List<Transaction> _items = [
  for (final t in (fixtures['GET /transactions'] as Map)['data'] as List)
    Transaction.fromJson(t as Map<String, dynamic>),
];

/// Transaksi pertama yang rinciannya ada di fixture.
final Transaction _first = _items.firstWhere(
  (t) => fixtures.containsKey('GET /transactions/${t.id}'),
);

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('CSV: titik koma, CRLF, kutip digandakan, null kosong', () {
    expect(
      buildCsv([
        ['a', 1, null],
        ['x;y', 'kata "q"', 'b\nc'],
      ]),
      'a;1;\r\n"x;y";"kata ""q""";"b\nc"',
    );
    final rows = txCsvRows(_items);
    expect(rows.first.length, rows[1].length);
  });

  test('rentang cepat melewati batas bulan', () {
    final p = txDatePresets(DateTime(2026, 3));
    expect(p['Kemarin'], ('2026-02-28', '2026-02-28'));
    expect(p['7 hari'], ('2026-02-23', '2026-03-01'));
    expect(p['Bulan ini'], ('2026-03-01', '2026-03-01'));
  });

  testWidgets('filter dikirim ke server, kosong tidak ikut', (tester) async {
    final server = await pumpPage(tester, const TransactionsPage());
    await screenshot(tester, 'transactions');
    final q = server.calls.last.query;
    expect(q['from'], q['to']);
    expect(q['limit'], 20);
    expect(q.containsKey('search'), isFalse);
    expect(q.containsKey('status'), isFalse);

    await tester.enterText(find.byType(TextField).first, ' TV 03 ');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(server.calls.last.query['search'], 'TV 03');
    expect(tester.takeException(), isNull);
  });

  testWidgets('pemilik membatalkan transaksi', (tester) async {
    final server = await pumpPage(
      tester,
      const TransactionsPage(),
      replies: {'POST /transactions/${_first.id}/void': null},
    );
    await tester.ensureVisible(find.text(_first.number));
    await tester.pump();
    await tester.tap(find.text(_first.number));
    await settle(tester);
    await screenshot(tester, 'transaction_detail');
    await tester.tap(find.text('Batalkan'));
    await settle(tester);
    await tester.tap(find.text('Batalkan transaksi'));
    await settle(tester);
    expect(
      server.calls.map((c) => c.key),
      contains('POST /transactions/${_first.id}/void'),
    );
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('kasir tidak bisa membatalkan; muat di layar 340', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const TransactionsPage(),
      role: 'kasir',
      size: const Size(340, 1400),
    );
    await screenshot(tester, 'transactions_340');
    await tester.ensureVisible(find.text(_first.number));
    await tester.pump();
    await tester.tap(find.text(_first.number));
    await settle(tester);
    expect(find.text('Cetak struk'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
