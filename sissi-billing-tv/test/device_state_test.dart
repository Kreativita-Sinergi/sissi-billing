import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/core/network/api_response.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  group('DeviceState parsing', () {
    test('REST envelope from a real unpaired device', () {
      final json =
          jsonDecode(fixture('state_unpaired.json')) as Map<String, dynamic>;
      final res = ApiResponse<DeviceState>.fromJson(
        json,
        (data) => DeviceState.fromJson(data! as Map<String, dynamic>),
      );
      expect(res.status, isTrue);
      final state = res.data!;
      expect(state.paired, isFalse);
      expect(state.pairCode, matches(RegExp(r'^\d{6}$')));
      expect(state.station, isNull);
      expect(state.packages, isEmpty);
      expect(state.warnBeforeMinutes, 5);
      expect(state.businessName, isNotEmpty);
      expect(state.serverUtcOffsetMinutes, 7 * 60);
    });

    test('WebSocket state with a running package session', () {
      final event = WsEvent.parse(fixture('ws_state_running.json'));
      expect(event, isA<StateEvent>());
      final state = (event as StateEvent).state;
      expect(state.paired, isTrue);
      expect(state.pairCode, isNull);
      final station = state.station!;
      expect(station.name, 'TV 03');
      expect(station.status, StationStatus.running);
      expect(station.consoleType, 'PS4');
      expect(station.pricePerHour, 8000);
      expect(station.device!.online, isTrue);
      final session = station.session!;
      expect(session.isPackage, isTrue);
      expect(session.bookedMinutes, 180);
      expect(session.remainingSeconds, 5400);
      expect(session.endsAt, DateTime.utc(2026, 10, 28, 9));
      expect(session.pausedAt, isNull);
      expect(session.orders, hasLength(2));
      expect(session.orders.first.qty, 2);
      expect(session.fnbAmount, 31000);
      expect(session.totalAmount, 44000);
      expect(session.serverTime, DateTime.utc(2026, 10, 28, 7, 30, 0, 500));
      expect(state.products.first.stock, isNotNull);
    });

    test('prepaid session: settled only when nothing is owed', () {
      final at = DateTime.utc(2026, 12, 19);
      expect(Session(startedAt: at, serverTime: at).settled, isFalse);
      expect(
        Session(
          startedAt: at,
          serverTime: at,
          prepaid: true,
          amountDue: 0,
        ).settled,
        isTrue,
      );
      expect(
        Session(
          startedAt: at,
          serverTime: at,
          prepaid: true,
          amountDue: 5000,
        ).settled,
        isFalse,
      );
    });

    test('Go nil slices (null) become empty lists', () {
      final state = DeviceState.fromJson({
        'device_id': 'x',
        'paired': true,
        'packages': null,
        'products': null,
        'server_time': '2026-10-28T10:00:00Z',
        'station': {
          'id': 's',
          'name': 'TV 01',
          'status': 'running',
          'session': {
            'billing_mode': 'open',
            'status': 'running',
            'started_at': '2026-10-28T09:00:00Z',
            'played_seconds': 3600,
            'remaining_seconds': null,
            'orders': null,
            'server_time': '2026-10-28T10:00:00Z',
          },
        },
      });
      expect(state.packages, isEmpty);
      expect(state.products, isEmpty);
      expect(state.serverUtcOffsetMinutes, 0);
      expect(state.station!.session!.orders, isEmpty);
      expect(state.station!.session!.remainingSeconds, isNull);
    });

    test('UTC offset parsing', () {
      expect(parseUtcOffsetMinutes('2026-10-28T10:53:38.9+07:00'), 420);
      expect(parseUtcOffsetMinutes('2026-10-28T10:53:38-03:30'), -210);
      expect(parseUtcOffsetMinutes('2026-10-28T10:53:38Z'), 0);
      expect(parseUtcOffsetMinutes('2026-10-28T10:53:38'), isNull);
    });
  });

  group('WsEvent', () {
    WsEvent parse(Object json) => WsEvent.parse(jsonEncode(json));

    test('warning', () {
      final e = parse({
        'type': 'warning',
        'data': {
          'station_id': 's',
          'station_name': 'TV 03',
          'session_id': 'abc',
          'minutes_left': 5,
          'remaining_seconds': 299,
        },
      });
      expect(e, isA<WarningEvent>());
      e as WarningEvent;
      expect(e.minutesLeft, 5);
      expect(e.remainingSeconds, 299);
      expect(e.sessionId, 'abc');
    });

    test('timeup / identify / message', () {
      expect(
        parse({
          'type': 'timeup',
          'data': {'session_id': 'abc', 'station_name': 'TV 03'},
        }),
        isA<TimeUpEvent>().having((e) => e.paid, 'paid', isFalse),
      );
      // Bayar di muka: sesi langsung selesai, TV tidak menyuruh ke kasir.
      expect(
        parse({
          'type': 'timeup',
          'data': {'session_id': 'abc', 'paid': true},
        }),
        isA<TimeUpEvent>().having((e) => e.paid, 'paid', isTrue),
      );
      final id = parse({
        'type': 'identify',
        'data': {'name': 'TV 03'},
      });
      expect((id as IdentifyEvent).name, 'TV 03');
      final msg = parse({
        'type': 'message',
        'data': {'text': 'Halo', 'from': 'Kasir'},
      });
      expect((msg as MessageEvent).text, 'Halo');
      expect(msg.from, 'Kasir');
    });

    test('unpaired with null data and with deleted', () {
      final plain = parse({'type': 'unpaired', 'data': null});
      expect((plain as UnpairedEvent).deleted, isFalse);
      final deleted = parse({
        'type': 'unpaired',
        'data': {'deleted': true},
      });
      expect((deleted as UnpairedEvent).deleted, isTrue);
    });

    test('open_input carries the HDMI input id', () {
      final e = parse({
        'type': 'open_input',
        'data': {'input_id': 'com.tv/.HdmiInputService/HW6'},
      });
      expect((e as OpenInputEvent).inputId, 'com.tv/.HdmiInputService/HW6');
      final auto = parse({'type': 'open_input', 'data': null});
      expect((auto as OpenInputEvent).inputId, isEmpty);
    });

    test('unknown type', () {
      expect(parse({'type': 'pong'}), isA<UnknownEvent>());
    });
  });
}
