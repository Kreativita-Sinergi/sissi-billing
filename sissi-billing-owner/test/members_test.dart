import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/features/members/members_page.dart';

import 'support/app_harness.dart';

const budi = '65914ec8-a1ad-4aa4-8c4b-e9f55429764e';

Map<String, dynamic> detail([Map<String, Object?> patch = const {}]) => {
  ...((fixtures['GET /members/$budi'] as Map)['data'] as Map).cast(),
  ...patch,
};

Future<void> openBudi(WidgetTester tester) async {
  await tester.tap(find.text('Budi Santoso'));
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await settle(tester);
}

/// Tunggu toast hilang supaya tidak ada timer tersisa.
Future<void> finish(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 10));

void main() {
  const size = Size(411, 1200);

  for (final w in [340.0, 411.0]) {
    testWidgets('daftar, rincian, dan lembar aksi muat di $w', (tester) async {
      final n = w.toInt();
      final settings = ((fixtures['GET /settings'] as Map)['data'] as Map)
          .cast<String, dynamic>();
      await pumpPage(
        tester,
        const MembersPage(),
        size: Size(w, 1000),
        replies: {
          'GET /settings': {...settings, 'loyalty_enabled': true},
          'GET /members/$budi': detail({
            'loyalty_points': 25,
            'time_minutes': 135,
            'note': 'Suka main FIFA',
          }),
        },
      );
      await screenshot(tester, 'members_$n');
      await openBudi(tester);
      await screenshot(tester, 'member_detail_$n');
      for (final (label, name) in [
        ('Isi ulang', 'topup'),
        ('Beli waktu', 'buytime'),
        ('Koreksi saldo', 'adjust'),
        ('Koreksi waktu', 'adjusttime'),
        ('Tukar poin', 'redeem'),
        ('Ubah data', 'edit'),
      ]) {
        await tester.tap(find.widgetWithText(FilledButton, label).last);
        await settle(tester);
        await screenshot(tester, 'member_${name}_$n');
        await tester.tap(find.byTooltip('Tutup').last);
        await settle(tester);
      }
    });
  }

  testWidgets('isi ulang & koreksi saldo', (tester) async {
    final server = await pumpPage(
      tester,
      const MembersPage(),
      size: size,
      replies: {
        'POST /members/$budi/topup': detail(),
        'POST /members/$budi/adjust': detail(),
      },
    );
    await openBudi(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Isi ulang'));
    await settle(tester);
    await tapText(tester, 'Rp100rb + bonus Rp10rb');
    await tapText(tester, 'QRIS');
    await tapText(tester, 'Terima Rp100.000');
    expect(server.calls.lastWhere((c) => c.key.endsWith('/topup')).body, {
      'amount': 100000,
      'bonus': 10000,
      'payment_method': 'qris',
      'note': '',
    });

    await tapText(tester, 'Koreksi saldo');
    await tapText(tester, 'Kurangi');
    await tester.enterText(find.byType(TextField).last, 'salah input');
    await tester.enterText(find.widgetWithText(TextField, '0').last, '5000');
    await settle(tester);
    await tapText(tester, 'Simpan');
    expect(server.calls.lastWhere((c) => c.key.endsWith('/adjust')).body, {
      'amount': -5000,
      'note': 'salah input',
    });
    await finish(tester);
  });

  testWidgets('beli waktu dengan isian sendiri', (tester) async {
    final trx = ((fixtures['GET /transactions'] as Map)['data'] as List).first;
    final server = await pumpPage(
      tester,
      const MembersPage(),
      size: size,
      replies: {'POST /members/$budi/time': trx},
    );
    await openBudi(tester);
    await tapText(tester, 'Beli waktu');
    await tapText(tester, 'Isi sendiri');
    await tester.enterText(find.widgetWithText(TextField, '60'), '90');
    await tester.enterText(find.widgetWithText(TextField, '0').last, '12000');
    await settle(tester);
    await tapText(tester, 'Beli 1 jam 30 mnt · Rp12.000');
    expect(server.calls.lastWhere((c) => c.key.endsWith('/time')).body, {
      'minutes': 90,
      'price': 12000,
      'payment_method': 'cash',
      'paid': 12000,
    });
    await finish(tester);
  });

  testWidgets('member baru: galat server tampil, lembar tetap terbuka', (
    tester,
  ) async {
    final server = await pumpPage(
      tester,
      const MembersPage(),
      size: size,
      replies: {
        'POST /members': const ApiException('Kode sudah dipakai', status: 409),
      },
    );
    await tapText(tester, 'Member baru');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama pelanggan'),
      'Sari',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'M0001'),
      'm0099',
    );
    await settle(tester);
    await tapText(tester, 'Simpan');
    expect(server.calls.lastWhere((c) => c.key == 'POST /members').body, {
      'name': 'Sari',
      'phone': '',
      'code': 'M0099',
      'note': '',
      'is_active': true,
    });
    expect(find.text('Kode sudah dipakai'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('kasir tidak bisa koreksi atau hapus', (tester) async {
    await pumpPage(tester, const MembersPage(), role: 'kasir', size: size);
    await openBudi(tester);
    expect(find.text('Koreksi saldo'), findsNothing);
    expect(find.text('Koreksi waktu'), findsNothing);
    await tapText(tester, 'Ubah data');
    expect(find.text('Hapus'), findsNothing);
  });

  test('urut & cari member', () {
    Member m(String name, int balance) => Member(
      id: name,
      name: name,
      balance: balance,
      createdAt: DateTime(2026),
    );
    final all = [m('budi', 1), m('Andi', 5), m('Citra', 9)];
    List<String> names(String q, MemberSort s) =>
        filterMembers(all, q, s).map((e) => e.name).toList();
    expect(names('', MemberSort.name), ['Andi', 'budi', 'Citra']);
    expect(names('i', MemberSort.balance), ['Citra', 'Andi', 'budi']);
    expect(names('and', MemberSort.name), ['Andi']);
  });
}
