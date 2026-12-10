import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/core/config/app_config.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/calls/models/order_message.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';

void main() {
  test('formatRupiah uses Indonesian thousands separators', () {
    expect(formatRupiah(45000), 'Rp 45.000');
    expect(formatRupiah(1250000), 'Rp 1.250.000');
    expect(formatRupiah(0), 'Rp 0');
  });

  test('formatHms / formatMinutes', () {
    expect(formatHms(0), '00:00:00');
    expect(formatHms(5400), '01:30:00');
    expect(formatHms(-5), '00:00:00');
    expect(formatHms(100 * 3600 + 61), '100:01:01');
    expect(formatMinutes(45), '45 menit');
    expect(formatMinutes(60), '1 jam');
    expect(formatMinutes(90), '1 jam 30 menit');
  });

  test('order message', () {
    const indomie = Product(id: 'a', name: 'Indomie Goreng', price: 8000);
    const esTeh = Product(id: 'b', name: 'Es Teh Manis', price: 4000);
    expect(
      buildOrderMessage(const [CartLine(indomie, 2), CartLine(esTeh, 1)]),
      '2x Indomie Goreng, 1x Es Teh Manis',
    );
    final long = [
      for (var i = 0; i < 40; i++)
        CartLine(Product(id: '$i', name: 'Menu nomor $i'), 1),
    ];
    expect(
      buildOrderMessage(long).length,
      lessThanOrEqualTo(AppConfig.callMessageMax),
    );
    expect(
      buildExtendMessage(const RentalPackage(name: '1 Jam', price: 8000)),
      'Tambah waktu: 1 Jam (Rp 8.000)',
    );
  });

  test('packagesFor filters by console type and sorts by duration', () {
    const packages = [
      RentalPackage(id: '1', name: 'Malam', durationMinutes: 360),
      RentalPackage(
        id: '2',
        name: '1 Jam PS3',
        consoleType: 'PS3',
        durationMinutes: 60,
      ),
      RentalPackage(
        id: '3',
        name: '1 Jam PS4',
        consoleType: 'PS4',
        durationMinutes: 60,
      ),
      RentalPackage(id: '4', name: 'Off', consoleType: 'PS4', isActive: false),
    ];
    expect(packagesFor(packages, 'PS4').map((p) => p.id), ['3', '1']);
  });

  test('server address normalisation', () {
    expect(normalizeServerUrl('192.168.1.10'), 'http://192.168.1.10:8080');
    expect(
      normalizeServerUrl(' 192.168.1.10:9000 '),
      'http://192.168.1.10:9000',
    );
    expect(normalizeServerUrl('http://10.0.0.2:8080/'), 'http://10.0.0.2:8080');
    expect(normalizeServerUrl(''), isNull);
    expect(normalizeServerUrl('192.168.1.10:99999'), isNull);
    // Server di internet: nama domain → https port 443.
    expect(
      normalizeServerUrl('billing.sissi.id'),
      'https://billing.sissi.id:443',
    );
    expect(
      normalizeServerUrl('https://billing.sissi.id'),
      'https://billing.sissi.id:443',
    );
    expect(
      normalizeServerUrl('http://billing.sissi.id'),
      'http://billing.sissi.id:8080',
    );
    expect(displayServer('https://billing.sissi.id:443'), 'billing.sissi.id');
    expect(
      deviceSocketUri('https://billing.sissi.id:443', 't').toString(),
      'wss://billing.sissi.id/api/v1/device/ws?token=t',
    );
    expect(
      deviceSocketUri('http://10.0.0.2:8080', 'abc').toString(),
      'ws://10.0.0.2:8080/api/v1/device/ws?token=abc',
    );
    expect(
      deviceSocketUri(
        'http://10.0.0.2:8080',
        'abc',
        appVersion: '1.0.3+4',
      ).toString(),
      'ws://10.0.0.2:8080/api/v1/device/ws?token=abc&app_version=1.0.3%2B4',
    );
    expect(displayServer('http://10.0.0.2:8080'), '10.0.0.2:8080');
  });
}
