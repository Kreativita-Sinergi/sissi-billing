import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';
import 'package:sissi_billing_tv/features/device/services/device_socket.dart';

void main() {
  test('parses station.power websocket event safely', () {
    final event = WsEvent.parse(
      '{"type":"station.power","data":{"action":"off","mode":"hdmi_cec","station_code":"TV01"}}',
    );
    expect(event, isA<StationPowerEvent>());
    final power = event as StationPowerEvent;
    expect(power.action, 'off');
    expect(power.mode, 'hdmi_cec');
    expect(power.stationCode, 'TV01');
  });

  // Server mati (restart/listrik padam): setiap percobaan sambung ulang harus
  // gagal dengan cepat, bukan menggantung selamanya.
  test('reconnecting after a failed connect does not hang', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close();
    final uri = Uri.parse('ws://127.0.0.1:$port/api/v1/device/ws');
    final socket = DeviceSocket();

    for (var i = 0; i < 3; i++) {
      await expectLater(
        socket
            .connect(uri, onEvent: (_) {}, onClosed: () {})
            .timeout(const Duration(seconds: 5)),
        throwsA(isNot(anyOf(isA<TestFailure>(), isA<TimeoutException>()))),
      );
    }
    expect(socket.isOpen, isFalse);
  });
}
