import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/monitor/checkout.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_page.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/features/monitor/station_card.dart';

import 'support/app_harness.dart';

Map<String, dynamic> _raw(String id) =>
    ((fixtures['GET /stations'] as Map)['data'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((s) => s['id'] == id);

Finder _card(String id) =>
    find.byWidgetPredicate((w) => w is StationCard && w.station.id == id);

Future<void> _tapIn(WidgetTester tester, String id, Finder what) async {
  await tester.scrollUntilVisible(
    _card(id),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  final f = find.descendant(of: _card(id), matching: what);
  await Scrollable.ensureVisible(tester.element(f), alignment: .5);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await Scrollable.ensureVisible(tester.element(f), alignment: .5);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

void main() {
  final running = fixtureStation((s) => s.status == 'running');
  final paused = fixtureStation((s) => s.status == 'paused');
  final ended = fixtureStation((s) => s.status == 'ended');
  final idle = fixtureStation((s) => s.status == 'idle');

  test('harga durasi bebas dibulatkan ke atas per Rp100', () {
    expect(priceFor(60, 7000), 7000);
    expect(priceFor(50, 7000), 5900);
  });

  test('rincian bayar: sewa + pesanan', () {
    final lines = checkoutLines(paused.session!, paused.session!);
    expect(lines.first.label, startsWith('Sewa · '));
    expect(
      lines.first.amount + lines.skip(1).fold<int>(0, (a, l) => a + l.amount),
      paused.session!.totalAmount,
    );
  });

  for (final w in [411.0, 340.0]) {
    testWidgets('monitor tampil di lebar $w', (tester) async {
      await pumpPage(tester, const MonitorPage(), size: Size(w, 914));
      await screenshot(tester, 'monitor_${w.toInt()}');
      expect(find.text(running.name), findsOneWidget);
      await tester.tap(find.text('Ringkas'));
      await settle(tester);
      await screenshot(tester, 'monitor_list_${w.toInt()}');
    });
  }

  testWidgets('filter status', (tester) async {
    await pumpPage(tester, const MonitorPage());
    await _tap(tester, find.textContaining('Waktu habis ·'));
    expect(find.byType(StationCard), findsOneWidget);
    expect(find.text(ended.name), findsOneWidget);
  });

  testWidgets('mulai argo dari lembar mulai sesi', (tester) async {
    final path = 'POST /stations/${idle.id}/start';
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      size: const Size(340, 914),
      replies: {path: _raw(idle.id)},
    );
    await _tapIn(tester, idle.id, find.byIcon(Icons.more_horiz_rounded));
    await screenshot(tester, 'monitor_start');
    for (final mode in ['Bebas', 'Saldo', 'Argo']) {
      await _tap(tester, find.text(mode));
    }
    await tester.enterText(
      find.widgetWithText(TextFormField, 'mis. Budi'),
      ' Andi ',
    );
    await tester.tap(find.text('Mulai Sekarang'));
    await settle(tester);
    final call = server.calls.singleWhere((c) => c.key == path);
    expect(call.body, {
      'billing_mode': 'open',
      'customer_name': 'Andi',
      'note': '',
    });
    expect(find.text('Mulai Sekarang'), findsNothing);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('jeda & tambah waktu', (tester) async {
    final pause = 'POST /sessions/${running.session!.id}/pause';
    final extend = 'POST /sessions/${paused.session!.id}/extend';
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      size: const Size(340, 914),
      replies: {pause: _raw(running.id), extend: _raw(paused.id)},
    );
    await _tapIn(tester, running.id, find.text('Jeda'));
    expect(server.calls.where((c) => c.key == pause), hasLength(1));
    await _tapIn(tester, paused.id, find.text('Waktu'));
    await screenshot(tester, 'monitor_extend');
    await _tap(tester, find.textContaining('+1 jam ·'));
    await tester.tap(find.textContaining('Tambah 1 jam'));
    await settle(tester);
    expect(server.calls.singleWhere((c) => c.key == extend).body, {
      'minutes': 60,
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('detail: pesanan, pindah, pesan F&B', (tester) async {
    final sid = paused.session!.id;
    final product = ((fixtures['GET /products'] as Map)['data'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((p) => p['is_active'] == true && p['stock'] != 0);
    final order = 'POST /sessions/$sid/orders';
    final move = 'POST /sessions/$sid/move';
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      size: const Size(340, 914),
      replies: {order: <String, dynamic>{}, move: _raw(idle.id)},
    );
    await _tapIn(tester, paused.id, find.text(paused.name));
    await screenshot(tester, 'monitor_detail');
    await tester.ensureVisible(find.text('Linimasa'));
    await tester.pump();
    await screenshot(tester, 'monitor_detail2');

    await _tap(tester, find.text('Pesan F&B'));
    await screenshot(tester, 'monitor_order');
    final row = find
        .ancestor(
          of: find.text(product['name'] as String).last,
          matching: find.byType(Row),
        )
        .first;
    await _tap(
      tester,
      find.descendant(of: row, matching: find.byIcon(Icons.add_rounded)),
    );
    await tester.tap(find.textContaining('Tambahkan 1 item'));
    await settle(tester);
    expect(server.calls.singleWhere((c) => c.key == order).body, {
      'product_id': product['id'],
      'qty': 1,
    });

    await _tap(tester, find.text('Pindah'));
    await _tap(tester, find.widgetWithText(ChoiceCard, idle.name));
    expect(server.calls.singleWhere((c) => c.key == move).body, {
      'station_id': idle.id,
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('bayar sesi yang habis', (tester) async {
    // Bunyi lunas: plugin audio tidak ada di lingkungan tes.
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    final s = ended.session!;
    final path = 'POST /sessions/${s.id}/checkout';
    final trx =
        (((fixtures['GET /transactions'] as Map)['data'] as List).first as Map)
            .cast<String, dynamic>();
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      replies: {path: trx},
    );
    await _tapIn(tester, ended.id, find.textContaining('Bayar '));
    await screenshot(tester, 'monitor_checkout');
    await tester.tap(find.textContaining('Terima '));
    await settle(tester);
    final body = server.calls.singleWhere((c) => c.key == path).body! as Map;
    expect(body['payment_method'], 'cash');
    expect(body['discount'], 0);
    expect(body.containsKey('member_id'), s.memberId != null);
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.textContaining(' lunas Rp'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('detail stasiun kosong', (tester) async {
    await pumpPage(tester, const MonitorPage(), size: const Size(340, 914));
    await _tapIn(tester, idle.id, find.text('Belum ada TV'));
    expect(find.text('Paket tersedia'), findsOneWidget);
    await screenshot(tester, 'monitor_idle_detail');
    await tester.tap(find.byIcon(Icons.close_rounded));
    await settle(tester);
    await screenshot(tester, 'monitor_idle_cards');
  });

  testWidgets('tombol cepat memulai paket', (tester) async {
    final path = 'POST /stations/${idle.id}/start';
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      replies: {path: _raw(idle.id)},
    );
    await _tapIn(tester, idle.id, find.text('1 jam'));
    final body = server.calls.singleWhere((c) => c.key == path).body! as Map;
    expect(body['billing_mode'], 'package');
    expect(body['package_id'], isNotEmpty);
    await tester.pump(const Duration(seconds: 7));
  });

  test('bayar di muka: hanya kekurangan yang ditagih', () {
    final raw = Map<String, dynamic>.from(_raw(paused.id)['session'] as Map);
    final orders = (raw['orders'] as List).cast<Map<String, dynamic>>();
    final s = PlaySession.fromJson({
      ...raw,
      'prepaid': true,
      'rental_paid': raw['rental_amount'],
      'amount_due': 0,
      'orders': [
        for (final o in orders) {...o, 'paid': true},
      ],
    });
    expect(dueLines(s), isEmpty);
    expect(s.liveDue(), 0);
    final owing = PlaySession.fromJson({
      ...raw,
      'prepaid': true,
      'rental_paid': 0,
      'amount_due': raw['total_amount'],
    });
    expect(
      dueLines(owing).fold<int>(0, (a, l) => a + l.amount),
      raw['total_amount'],
    );
  });

  testWidgets('paket dibayar di muka: tombol cepat membuka pembayaran', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    final path = 'POST /stations/${idle.id}/start';
    final trx =
        (((fixtures['GET /transactions'] as Map)['data'] as List).first as Map)
            .cast<String, dynamic>();
    final settings = {
      ...((fixtures['GET /settings'] as Map)['data'] as Map)
          .cast<String, dynamic>(),
      'prepay_packages': true,
    };
    final server = await pumpPage(
      tester,
      const MonitorPage(),
      replies: {
        'GET /settings': settings,
        path: {..._raw(idle.id), 'transaction': trx},
      },
    );
    await _tapIn(tester, idle.id, find.text('1 jam'));
    expect(server.calls.where((c) => c.key == path), isEmpty);
    await screenshot(tester, 'monitor_prepay');
    await _tap(tester, find.text('Uang pas'));
    await _tap(tester, find.textContaining('Terima & Mulai'));
    final body = server.calls.singleWhere((c) => c.key == path).body! as Map;
    expect(body['billing_mode'], 'package');
    expect(body['package_id'], isNotEmpty);
    final pay = body['pay'] as Map;
    expect(pay['payment_method'], 'cash');
    expect(pay['paid'], greaterThan(0));
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.textContaining('mulai main'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('tanpa stasiun', (tester) async {
    await pumpPage(
      tester,
      const MonitorPage(),
      replies: {'GET /stations': <dynamic>[]},
    );
    expect(find.text('Tambah stasiun'), findsOneWidget);
  });

  test('perawatan ikut filter kosong', () {
    final m = Station.fromJson({..._raw(idle.id), 'status': 'maintenance'});
    expect(matchesFilter(m, 'idle'), isTrue);
    expect(m.idleState.ready, isFalse);
  });
}
