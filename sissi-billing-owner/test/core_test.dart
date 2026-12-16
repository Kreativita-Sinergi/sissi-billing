import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/print/escpos.dart';
import 'package:sissi_billing_owner/core/print/receipt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/tenant_access.dart';
import 'package:sissi_billing_owner/features/auth/register_form.dart';
import 'package:sissi_billing_owner/features/payment/payment_calc.dart';

import 'support/app_harness.dart';

/// Sesi contoh dari server, dasar untuk sesi di tes.
Map<String, dynamic> get _session => {
  ...((fixtures['GET /stations'] as Map)['data'] as List)
      .cast<Map<String, dynamic>>()
      .map((s) => s['session'])
      .whereType<Map<String, dynamic>>()
      .first,
};

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('hitungan bayar', () {
    test('diskon, pajak, dan poin', () {
      final c = PaymentCalc(
        subtotal: 50000,
        discount: 5000,
        taxPercent: 10,
        availablePoints: 100,
        wantedPoints: 10,
        pointValue: 500,
      );
      expect(c.maxPoints, 90);
      expect(c.pointsDiscount, 5000);
      expect(c.tax, 4000);
      expect(c.total, 44000);
      expect(c.quickCash, [44000, 45000, 50000, 60000, 100000]);
    });

    test('poin tidak melebihi tagihan', () {
      final c = PaymentCalc(
        subtotal: 1200,
        discount: 0,
        taxPercent: 0,
        availablePoints: 100,
        wantedPoints: 100,
        pointValue: 500,
      );
      expect(c.points, 3);
      expect(c.total, 0);
    });
  });

  group('jam sesi', () {
    final t = DateTime.utc(2026, 1, 1, 10);
    Map<String, dynamic> json(String status) => {
      ..._session,
      'billing_mode': 'package',
      'status': status,
      'server_time': t.toIso8601String(),
      'started_at': t.toIso8601String(),
      'played_seconds': 600,
      'remaining_seconds': 60,
      'booked_minutes': 20,
      'rental_amount': 10000,
      'fnb_amount': 5000,
    };
    final later = t.add(const Duration(seconds: 90));

    test('berjalan: waktu maju, sisa tidak minus', () {
      final s = PlaySession.fromJson(json('running'));
      expect(s.livePlayed(later), 690);
      expect(s.liveRemaining(later), 0);
      expect(s.liveTotal(later), 15000);
    });

    test('dijeda: waktu berhenti', () {
      final s = PlaySession.fromJson(json('paused'));
      expect(s.livePlayed(later), 600);
      expect(s.liveRemaining(later), 60);
    });

    test('argo: menit berikutnya menambah tagihan sesuai pembulatan', () {
      final s = PlaySession.fromJson({
        ...json('running'),
        'billing_mode': 'open',
        'remaining_seconds': null,
        'price_per_hour': 12000,
        'rounding_minutes': 5,
        'min_minutes': 0,
        'current_price_per_hour': 12000,
        'rental_amount': 2000,
      });
      expect(s.liveRental(t), 2000);
      expect(s.liveRental(t.add(const Duration(seconds: 1))), 3000);
    });
  });

  test('alamat server', () {
    expect(normalizeServerUrl('192.168.1.5'), 'http://192.168.1.5:8080');
    expect(normalizeServerUrl('192.168.1.5:9000/x'), 'http://192.168.1.5:9000');
    expect(normalizeServerUrl('contoh.id'), 'https://contoh.id:443');
    expect(normalizeServerUrl('ftp://x'), isNull);
    expect(normalizeServerUrl(' '), isNull);
    expect(isDefaultServer('https://apibilling.sissi.id'), isTrue);
    expect(
      monitorSocketUri('https://contoh.id:443', 'a b').toString(),
      startsWith('wss://contoh.id'),
    );
  });

  test('status langganan memakai tanggal, bukan hanya status tersimpan', () {
    final now = DateTime.utc(2026, 1, 10);
    Tenant t(Map<String, dynamic> j) =>
        Tenant.fromJson({'id': 't', 'name': 'Rental', ...j});
    expect(
      tenantAccess(
        t({'status': 'trial', 'trial_ends_at': '2026-01-09T00:00:00Z'}),
        now,
      ),
      'trial_expired',
    );
    expect(
      tenantAccess(
        t({'status': 'active', 'paid_until': '2026-02-01T00:00:00Z'}),
        now,
      ),
      'active',
    );
    expect(isSuspendedError(403, 'TRIAL_EXPIRED', ''), isTrue);
    expect(isSuspendedError(403, null, 'Hanya pemilik'), isFalse);
  });

  test('pendaftaran', () {
    expect(normalizePhone('+62 812-3456-7890'), '081234567890');
    expect(normalizePhone('021555'), '');
    expect(
      validateRegister({
        'business_name': 'Rental A',
        'name': 'Budi',
        'email': 'budi@contoh.id',
        'phone': '081234567890',
        'password': 'rahasia1',
        'confirm': 'rahasia2',
      }).keys,
      ['confirm'],
    );
  });

  test('struk muat di kertas 58 mm dan hanya ASCII', () {
    final list = (fixtures['GET /transactions'] as Map)['data'] as List;
    final trx = Transaction.fromJson((list.first as Map).cast());
    final settings = Settings.fromJson(
      ((fixtures['GET /settings'] as Map)['data'] as Map).cast(),
    );
    final bytes = toEscPos(receiptLines(trx, settings), 58);
    expect(bytes.take(2), [0x1b, 0x40]);
    // Teks tercetak saja: baris di antara LF, tanpa perintah ESC/GS.
    final text = String.fromCharCodes(bytes);
    expect(text, contains(trx.number));
    expect(bytes.every((b) => b < 0x80), isTrue);
    for (final row in layoutRow(
      'Paket main tiga jam akhir pekan',
      '45.000',
      32,
    )) {
      expect(row.length, lessThanOrEqualTo(32));
    }
  });
}
