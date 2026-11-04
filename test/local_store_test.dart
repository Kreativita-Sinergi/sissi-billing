import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';

void main() {
  group('LocalStore.useDefaultServer', () {
    test('new TV gets the built-in internet server', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      await store.useDefaultServer(defaultServerUrl);
      expect(store.serverUrl, 'https://apibilling.sissi.id:443');
      expect(isDefaultServer(store.serverUrl!), isTrue);
    });

    test('a chosen LAN server and its pairing survive a restart', () async {
      SharedPreferences.setMockInitialValues({
        'server_url': 'http://192.168.1.5:8080',
        'device_token': 'tok',
      });
      final store = LocalStore(await SharedPreferences.getInstance());
      await store.useDefaultServer(defaultServerUrl);
      expect(store.serverUrl, 'http://192.168.1.5:8080');
      expect(store.token, 'tok');
      expect(isDefaultServer(store.serverUrl!), isFalse);
    });
  });
}
