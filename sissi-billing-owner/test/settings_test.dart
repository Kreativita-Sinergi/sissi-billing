import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sissi_billing_owner/features/settings/qr_links_sheet.dart';
import 'package:sissi_billing_owner/features/settings/qris_card.dart';
import 'package:sissi_billing_owner/features/settings/settings_page.dart';
import 'package:sissi_billing_owner/features/settings/users_page.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';

import 'support/app_harness.dart';

Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

/// Buang halaman supaya timer sinkron & tautan waktu berhenti.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Sissi Owner',
      packageName: 'id.sissi.owner',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  test('data URL hanya untuk PNG, JPG, WebP', () {
    expect(
      imageDataUrl(Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0])),
      startsWith('data:image/jpeg;base64,'),
    );
    expect(
      imageDataUrl(Uint8List.fromList('RIFF0000WEBP'.codeUnits)),
      startsWith('data:image/webp;base64,'),
    );
    expect(imageDataUrl(Uint8List.fromList('GIF89a'.codeUnits)), isNull);
    expect(imageDataUrl(Uint8List(0)), isNull);
  });

  test('tautan QR meja: kode di-escape, HTML aman', () {
    expect(
      tableUrl('https://x.id', 'sissi', 'TV 01'),
      'https://x.id/q/sissi/TV%2001',
    );
    final s = fixtureStation((_) => true);
    final html = qrPrintHtml('A <b> & B', [s], (_) => 'https://x.id/q');
    expect(html, contains('A &lt;b&gt; &amp; B'));
    expect(html, contains('<svg'));
  });

  testWidgets('simpan profil mengirim semua setelan', (tester) async {
    final server = await pumpPage(
      tester,
      const SettingsPage(),
      size: const Size(411, 4200),
      replies: {'PUT /settings': null},
    );
    await screenshot(tester, 'settings');
    await tester.enterText(_field('Nama rental'), ' Sissi Baru ');
    await tester.enterText(_field('Pajak (%)'), '2,5');
    await settle(tester);
    await _tap(tester, find.text('Billing PC warnet'));
    await _tap(tester, find.text('Simpan pengaturan'));
    final put = server.calls.singleWhere((c) => c.key == 'PUT /settings');
    expect(put.body, {
      'business_name': 'Sissi Baru',
      'address': 'Jl. Merdeka No. 10',
      'phone': '0812-0000-0000',
      'warn_before_minutes': 5,
      'tax_percent': 2.5,
      'receipt_footer': 'Terima kasih, sampai main lagi!',
      'idle_message': 'Silakan hubungi kasir untuk mulai bermain',
      'booking_hold_minutes': 15,
      'pc_offline_grace_minutes': 10,
      'loyalty_enabled': false,
      'loyalty_earn_per_rp': 10000,
      'loyalty_point_value_rp': 500,
      'enable_console': true,
      'enable_pc': false,
      'prepay_packages': false,
    });
    await _close(tester);
  });

  testWidgets('pilih background TV bawaan lalu simpan', (tester) async {
    final server = await pumpPage(
      tester,
      const SettingsPage(),
      size: const Size(411, 4200),
      replies: {'PUT /settings/tv-background': null},
    );
    await _tap(tester, find.text('Senja'));
    await _tap(tester, find.widgetWithText(AppButton, 'Simpan'));
    final put = server.calls.singleWhere(
      (c) => c.key == 'PUT /settings/tv-background',
    );
    expect(put.body, {'background': 'senja', 'dim': 35, 'image': ''});
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('kasir hanya melihat; muat di layar 340', (tester) async {
    final server = await pumpPage(
      tester,
      const SettingsPage(),
      role: 'kasir',
      size: const Size(340, 4200),
    );
    await screenshot(tester, 'settings_340');
    expect(find.text('Hanya pemilik yang bisa mengubah'), findsOneWidget);
    expect(find.text('Simpan pengaturan'), findsNothing);
    expect(find.text('Upload QRIS'), findsNothing);
    expect(
      find.text('Hanya pemilik yang bisa mengganti background TV.'),
      findsOneWidget,
    );
    expect(find.text('Sinkron cloud'), findsNothing);
    expect(
      server.calls.map((c) => c.key),
      isNot(contains('GET /sync/status')),
    );
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('kunci sinkron baru tampil sekali', (tester) async {
    await pumpPage(
      tester,
      const SettingsPage(),
      size: const Size(340, 4600),
      replies: {
        'POST /sync/key': {'sync_key': 'sbs_rahasia123'},
      },
    );
    await _tap(tester, find.text('Buat kunci sinkron'));
    expect(find.text('sbs_rahasia123'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('lembar QR meja', (tester) async {
    await pumpPage(
      tester,
      const SettingsPage(),
      size: const Size(340, 740),
    );
    await _tap(tester, find.text('Buka QR & link'));
    await screenshot(tester, 'qr_links_340');
    expect(find.text('Cetak semua QR meja'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('tambah kasir khusus PC', (tester) async {
    final server = await pumpPage(
      tester,
      const UsersPage(),
      replies: {'POST /users': null},
    );
    await screenshot(tester, 'users');
    await _tap(tester, find.text('Tambah pengguna'));
    await tester.enterText(_field('Nama'), 'Budi');
    await tester.enterText(_field('Username'), 'Budi Kasir');
    await tester.enterText(_field('Password'), '123');
    await _tap(tester, find.text('PC warnet'));
    await _tap(tester, find.text('Simpan'));
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    await screenshot(tester, 'user_form');
    await tester.enterText(_field('Password'), 'rahasia');
    await _tap(tester, find.text('Simpan'));
    final post = server.calls.singleWhere((c) => c.key == 'POST /users');
    expect(post.body, {
      'name': 'Budi',
      'username': 'budikasir',
      'password': 'rahasia',
      'role': 'kasir',
      'is_active': true,
      'station_scope': 'pc',
    });
    await tester.pump(const Duration(seconds: 6));
  });
}
