import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/session_clock.dart';

void main() {
  final serverTime = DateTime.utc(2026, 11, 4, 12);

  group('SessionClock', () {
    test('argo: biaya bertambah per menit dengan harga berlaku', () {
      final session = Session(
        pricePerHour: 6000,
        currentPricePerHour: 6000,
        playedSeconds: 600,
        rentalAmount: 1000,
        fnbAmount: 5000,
        startedAt: serverTime.subtract(const Duration(minutes: 10)),
        serverTime: serverTime,
      );
      // Jam PC 1 jam lebih cepat dari server: tidak berpengaruh.
      final receivedAt = serverTime.add(const Duration(hours: 1));
      final clock = SessionClock(session: session, receivedAt: receivedAt);
      final now = receivedAt.add(const Duration(minutes: 10));
      expect(clock.playedSeconds(now), 1200);
      // 10 menit ekstra × Rp100/menit.
      expect(clock.estimatedRental(now), 2000);
      expect(clock.estimatedTotal(now), 7000);
      expect(clock.remainingSeconds(now), isNull);
    });

    test('dijeda: waktu & biaya beku', () {
      final session = Session(
        status: StationStatus.paused,
        pricePerHour: 6000,
        playedSeconds: 600,
        rentalAmount: 1000,
        startedAt: serverTime,
        serverTime: serverTime,
      );
      final clock = SessionClock(session: session, receivedAt: serverTime);
      final later = serverTime.add(const Duration(minutes: 30));
      expect(clock.playedSeconds(later), 600);
      expect(clock.estimatedRental(later), 1000);
    });

    test('paket: sisa waktu turun dan tidak negatif', () {
      final session = Session(
        billingMode: BillingMode.package,
        bookedMinutes: 60,
        remainingSeconds: 120,
        startedAt: serverTime,
        serverTime: serverTime,
      );
      final clock = SessionClock(session: session, receivedAt: serverTime);
      expect(
        clock.remainingSeconds(serverTime.add(const Duration(seconds: 30))),
        90,
      );
      expect(
        clock.remainingSeconds(serverTime.add(const Duration(minutes: 5))),
        0,
      );
    });
  });

  test('estimateOpenRental sama dengan server (minimum & pembulatan)', () {
    expect(estimateOpenRental(0, 6000), 0);
    expect(estimateOpenRental(61, 6000), 200);
    expect(estimateOpenRental(60, 6000, minMinutes: 30), 3000);
    expect(estimateOpenRental(16 * 60, 6000, roundingMinutes: 15), 3000);
  });

  group('server address', () {
    test('IP lokal → http:8080, domain → https:443', () {
      expect(normalizeServerUrl('192.168.1.5'), 'http://192.168.1.5:8080');
      expect(normalizeServerUrl('192.168.1.5:9000'), 'http://192.168.1.5:9000');
      expect(
        normalizeServerUrl('billing.sissi.id'),
        'https://billing.sissi.id:443',
      );
      expect(normalizeServerUrl(''), isNull);
      expect(normalizeServerUrl('ftp://x.id'), isNull);
    });

    test('URL WebSocket ikut skema', () {
      expect(
        deviceSocketUri('https://x.id:443', 'tok').toString(),
        'wss://x.id/api/v1/device/ws?token=tok',
      );
      expect(displayServer('https://x.id:443'), 'x.id');
      expect(displayServer('http://10.0.0.2:8080'), '10.0.0.2:8080');
    });
  });

  test('formatCountdown', () {
    expect(formatCountdown(65), '01:05');
    expect(formatCountdown(3725), '01:02:05');
  });
}
