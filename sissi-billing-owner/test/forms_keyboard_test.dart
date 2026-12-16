import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/auth/login_page.dart';
import 'package:sissi_billing_owner/features/auth/register_page.dart';
import 'package:sissi_billing_owner/features/bookings/booking_form_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/package_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/product_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/products_page.dart';
import 'package:sissi_billing_owner/features/catalog/rate_plan_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/rate_rule_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/station_sheet.dart';
import 'package:sissi_billing_owner/features/devices/pair_sheet.dart';
import 'package:sissi_billing_owner/features/members/member_balance_sheets.dart';
import 'package:sissi_billing_owner/features/members/member_form_sheet.dart';
import 'package:sissi_billing_owner/features/members/member_time_sheets.dart';
import 'package:sissi_billing_owner/features/members/members_page.dart';
import 'package:sissi_billing_owner/features/monitor/order_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/start_sheet.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/features/pos/pos_page.dart';
import 'package:sissi_billing_owner/features/pos/product_tile.dart';
import 'package:sissi_billing_owner/features/settings/change_password_sheet.dart';
import 'package:sissi_billing_owner/features/settings/settings_page.dart';
import 'package:sissi_billing_owner/features/settings/user_form_sheet.dart';
import 'package:sissi_billing_owner/features/shell/app_shell.dart';
import 'package:sissi_billing_owner/features/shift/shift_sheets.dart';
import 'package:sissi_billing_owner/features/transactions/transactions_page.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

import 'support/app_harness.dart';

Object? _data(String key) => (fixtures[key] as Map)['data'];

MemberDetail _member() => MemberDetail.fromJson(
  _data(
        fixtures.keys.firstWhere(
          (k) => RegExp(r'^GET /members/[^/]+$').hasMatch(k),
        ),
      )!
      as Map<String, dynamic>,
);

void Function(BuildContext) _sheet(Widget Function() w) =>
    (c) => showSheet<void>(c, (_) => w());

/// Semua form yang punya kolom ketik.
final _forms = <String, void Function(BuildContext)>{
  'produk': _sheet(() => const ProductSheet()),
  'paket': _sheet(() => const PackageSheet()),
  'tarif': _sheet(() => const RatePlanSheet()),
  'aturan tarif': _sheet(
    () => RateRuleSheet(
      plan: RatePlan.fromJson(
        (_data('GET /rate-plans')! as List).first as Map<String, dynamic>,
      ),
    ),
  ),
  'stasiun': _sheet(() => const StationSheet()),
  'pasangkan': _sheet(() => const PairSheet()),
  'pengguna': _sheet(() => const UserFormSheet(null)),
  'mulai sesi': _sheet(
    () => StartSheet(fixtureStation((s) => s.session == null)),
  ),
  'pesanan': _sheet(
    () => OrderSheet(fixtureStation((s) => s.session != null)),
  ),
  'booking': showBookingForm,
  'member': showMemberForm,
  'top up': (c) => showTopup(c, _member()),
  'koreksi saldo': (c) => showAdjustBalance(c, _member()),
  'tukar poin': (c) => showRedeemPoints(c, _member()),
  'koreksi waktu': (c) => showAdjustTime(c, _member()),
  'buka shift': showOpenShift,
  'tutup shift': (c) => showCloseShift(
    c,
    Shift.fromJson(_data('GET /shifts/current')! as Map<String, dynamic>),
  ),
  'ganti password': showChangePassword,
  'bayar': (c) => showPayment(
    c,
    title: 'Bayar',
    lines: const [(label: 'Es Teh', amount: 5000, caption: null)],
    onPay: (_) => throw UnimplementedError(),
  ),
};

final _pages = <String, Widget>{
  'masuk': const LoginPage(),
  'daftar': const RegisterPage(),
  'kasir': const AppShell(path: '/pos', child: PosPage()),
  'transaksi': const AppShell(path: '/transaksi', child: TransactionsPage()),
  'member': const AppShell(path: '/member', child: MembersPage()),
  'produk': const AppShell(path: '/produk', child: ProductsPage()),
  'pengaturan': const AppShell(path: '/pengaturan', child: SettingsPage()),
};

/// Layar dan tinggi keyboard, termasuk tablet kecil dan HP rebah.
const _screens = [
  ('tablet mendatar', Size(1280, 800), 380.0),
  ('tablet tegak', Size(800, 1280), 400.0),
  ('tablet kecil', Size(960, 600), 310.0),
  ('HP', Size(411, 914), 320.0),
  ('HP rebah', Size(780, 360), 200.0),
];

/// Sentuh setiap kolom dengan keyboard terbuka: seluruh kolom harus terlihat.
Future<void> _checkFields(
  WidgetTester tester,
  Size size,
  double keyboard,
) async {
  final fields = find.byType(EditableText);
  final n = fields.evaluate().length;
  expect(n, greaterThan(0), reason: 'tidak ada kolom');
  for (var i = 0; i < n; i++) {
    if (!tester.widget<EditableText>(fields.at(i)).focusNode.canRequestFocus) {
      continue;
    }
    tester.view.viewInsets = FakeViewPadding.zero;
    await settle(tester);
    await tester.ensureVisible(fields.at(i));
    await tester.showKeyboard(fields.at(i));
    await settle(tester);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 2);
    await settle(tester);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'kolom $i');
    final r = tester.getRect(fields.at(i));
    expect(r.bottom, lessThanOrEqualTo(size.height - keyboard + .5));
    final target = tester.renderObject(fields.at(i));
    bool visible(Offset p) => tester.hitTestOnBinding(p).path.any((e) {
      var o = e.target is RenderObject ? e.target as RenderObject : null;
      while (o != null && o != target) {
        o = o.parent;
      }
      return o == target;
    });
    expect(
      visible(r.topRight + const Offset(-4, 1)),
      isTrue,
      reason: 'atas kolom $i terpotong ($r)',
    );
    // Gagang kursor bisa menutupi salah satu sudut bawah.
    expect(
      visible(r.bottomLeft + const Offset(2, -1)) ||
          visible(r.bottomRight - const Offset(4, 1)),
      isTrue,
      reason: 'bawah kolom $i terpotong ($r)',
    );
  }
}

void main() {
  for (final (name, size, keyboard) in _screens) {
    for (final e in _forms.entries) {
      testWidgets('$name: form ${e.key}', (tester) async {
        await pumpPage(
          tester,
          Builder(
            builder: (c) => TextButton(
              onPressed: () => e.value(c),
              child: const Text('buka'),
            ),
          ),
          size: size,
        );
        await tester.tap(find.text('buka'));
        await settle(tester);
        await _checkFields(tester, size, keyboard);
      });
    }
    for (final e in _pages.entries) {
      testWidgets('$name: halaman ${e.key}', (tester) async {
        await pumpPage(tester, e.value, size: size);
        if (e.key == 'kasir' && size.width > 1000) {
          await tester.tap(find.byType(ProductTile).first);
          await settle(tester);
        }
        await _checkFields(tester, size, keyboard);
        // Jeda pencarian (debounce) selesai dulu.
        await tester.pump(const Duration(seconds: 2));
      });
    }
  }
}
