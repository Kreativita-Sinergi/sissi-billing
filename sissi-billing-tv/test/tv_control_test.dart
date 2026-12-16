// Perintah sengaja dipisah supaya urutannya terbaca per langkah.
// ignore_for_file: cascade_invocations

import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/alerts/models/alert_models.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';
import 'package:sissi_billing_tv/features/device/services/device_service.dart';
import 'package:sissi_billing_tv/features/tv_control/controllers/tv_control_controller.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';
import 'package:sissi_billing_tv/features/tv_control/services/tv_driver.dart';

class FakeDriver extends TvDriver {
  FakeDriver() : super(const TvNative());
  final calls = <String>[];
  int failures = 0;

  @override
  Future<void> run(TvControl control, String command) async {
    calls.add(command);
    if (failures > 0) {
      failures--;
      throw const TvControlException('alat mati');
    }
  }
}

class FakeService implements DeviceService {
  final results = <TvControlResult>[];

  @override
  Future<void> reportTvControl(TvControlResult result) async =>
      results.add(result);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class SilentAlerts extends AlertsController {
  @override
  AlertsState build() => const AlertsState();
  @override
  void toast(String text, {ToastTone tone = ToastTone.info}) {}
}

void main() {
  late FakeDriver driver;
  late FakeService service;

  TvControlController setUpController(TvControl control) {
    driver = FakeDriver();
    service = FakeService();
    final c = ProviderContainer(
      overrides: [
        tvDriverProvider.overrideWithValue(driver),
        deviceServiceProvider.overrideWithValue(service),
        alertsControllerProvider.overrideWith(SilentAlerts.new),
      ],
    );
    addTearDown(c.dispose);
    return c.read(tvControlControllerProvider.notifier)..configure(control);
  }

  const ir = TvControl(mode: TvMode.broadlink);

  test('waking the TV restores the screen the session needs', () {
    fakeAsync((async) {
      final tv = setUpController(ir);
      // State sesi tiba lebih dulu daripada perintah daya.
      tv
        ..show(TvCommand.ps)
        ..power(on: true, manual: false);
      async.elapse(const Duration(seconds: 2));
      expect(driver.calls, ['ps', 'on']);
      async.elapse(const Duration(seconds: 10));
      expect(driver.calls, ['ps', 'on', 'ps']);
      expect(tv.onConsole, isTrue);

      // TV sudah menyala: tidak perlu memilih layar lagi.
      tv.power(on: true, manual: false);
      async.elapse(const Duration(seconds: 20));
      expect(driver.calls, ['ps', 'on', 'ps', 'on']);
    });
  });

  test('a power toggle never flips a TV that is already right', () {
    fakeAsync((async) {
      final tv = setUpController(ir.copyWith(powerToggle: true));
      tv.power(on: true, manual: false);
      async.elapse(const Duration(seconds: 1));
      expect(driver.calls, isEmpty);
      tv.power(on: false, manual: false);
      async.elapse(const Duration(seconds: 1));
      tv.power(on: false, manual: false);
      async.elapse(const Duration(seconds: 1));
      expect(driver.calls, ['off']);
      // Kasir menekan sendiri: tetap dikirim.
      tv.power(on: false, manual: true);
      async.elapse(const Duration(seconds: 1));
      expect(driver.calls, ['off', 'off']);
    });
  });

  test('retries, drops stale switches, and reports failures', () {
    fakeAsync((async) {
      final tv = setUpController(ir);
      driver.failures = 1;
      tv.show(TvCommand.ps);
      async.elapse(const Duration(milliseconds: 100));
      tv.show(TvCommand.billing);
      async.elapse(const Duration(seconds: 10));
      expect(driver.calls, ['ps', 'billing']);
      expect(service.results, isEmpty);

      driver.failures = 3;
      tv.show(TvCommand.ps);
      async.elapse(const Duration(seconds: 10));
      expect(service.results.single.ok, isFalse);
      expect(service.results.single.id, isEmpty);
    });
  });

  test('a menu sequence is not repeated after a failure', () {
    fakeAsync((async) {
      final tv = setUpController(
        ir.copyWith(
          commands: {
            TvCommand.ps: const [TvStep(code: 'AAAA'), TvStep(code: 'AAAA')],
          },
        ),
      );
      driver.failures = 1;
      tv.show(TvCommand.ps);
      async.elapse(const Duration(seconds: 10));
      expect(driver.calls, ['ps']);
      expect(service.results, hasLength(1));
    });
  });

  test('power fails clearly when TV control is not set up', () async {
    final tv = setUpController(const TvControl());
    await expectLater(
      tv.power(on: false, manual: true),
      throwsA(isA<TvControlException>()),
    );
  });

  test('HTTP steps carry the method, body and token', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final seen = <String>[];
    server.listen((r) async {
      final body = await utf8.decodeStream(r);
      seen.add(
        '${r.method} ${r.uri} ${r.headers.value('authorization')} $body',
      );
      if (r.uri.path == '/cm') r.response.write('{"Command":"Unknown"}');
      if (r.uri.path == '/no') r.response.statusCode = 500;
      await r.response.close();
    });
    final base = 'http://127.0.0.1:${server.port}';
    final d = TvDriver(const TvNative());
    TvControl http(TvStep step) => TvControl(
      mode: TvMode.http,
      token: 'abc',
      commands: {
        TvCommand.ps: [step],
      },
    );
    await d.run(
      http(TvStep(method: 'POST', url: '$base/x', body: '{"a":1}')),
      TvCommand.ps,
    );
    expect(seen.single, 'POST /x Bearer abc {"a":1}');
    for (final path in ['/cm?cmnd=IRSend {"Bits":32}', '/no']) {
      await expectLater(
        d.run(http(TvStep(url: '$base$path')), TvCommand.ps),
        throwsA(isA<TvControlException>()),
      );
    }
    await expectLater(
      d.run(http(const TvStep()), TvCommand.off),
      throwsA(isA<TvControlException>()),
    );
  });

  test('CEC frames use the physical HDMI ports', () {
    expect(cecFrames(TvCommand.ps, psPort: 1, stbPort: 2), ['4f 82 10 00']);
    expect(cecFrames(TvCommand.billing, psPort: 1, stbPort: 2), [
      '40 04',
      '4f 82 20 00',
    ]);
    expect(cecFrames(TvCommand.off, psPort: 1, stbPort: 2), ['40 36']);
  });

  test('parses settings and tolerates servers without them', () {
    const base = {'server_time': '2026-12-16T09:00:00+07:00'};
    expect(DeviceState.fromJson(base).tvControl, const TvControl());
    final event = WsEvent.parse(
      '{"type":"tv_control","data":{"id":"1","action":"run","command":"ps",'
      '"control":{"mode":"http","commands":{"ps":[{"url":"http://a/"}]}}}}',
    );
    expect(
      (event as TvControlEvent).control.commands['ps']!.single.method,
      'GET',
    );
  });
}
