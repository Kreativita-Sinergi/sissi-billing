import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';
import 'package:sissi_billing_tv/features/device/models/session_clock.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';

Session session({
  String mode = BillingMode.package,
  String status = StationStatus.running,
  int played = 5400,
  int? remaining = 5400,
  int booked = 180,
  int rental = 13000,
  int price = 8000,
}) => Session(
  billingMode: mode,
  status: status,
  playedSeconds: played,
  remainingSeconds: remaining,
  bookedMinutes: booked,
  rentalAmount: rental,
  fnbAmount: 2000,
  pricePerHour: price,
  startedAt: DateTime.utc(2026, 10, 28, 6),
  serverTime: DateTime.utc(2026, 10, 28, 7, 30),
);

void main() {
  // TV clock is 47 minutes behind the server — must not matter.
  final receivedAt = DateTime.utc(2026, 10, 28, 6, 43);

  group('SessionClock', () {
    test('running package counts down from the snapshot', () {
      final clock = SessionClock(session: session(), receivedAt: receivedAt);
      expect(clock.remainingSeconds(receivedAt), 5400);
      final later = receivedAt.add(const Duration(seconds: 90));
      expect(clock.remainingSeconds(later), 5310);
      expect(clock.playedSeconds(later), 5490);
      expect(clock.progress(later), closeTo(5310 / (180 * 60), 1e-9));
    });

    test('remaining is clamped at zero', () {
      final clock = SessionClock(
        session: session(remaining: 10),
        receivedAt: receivedAt,
      );
      expect(
        clock.remainingSeconds(receivedAt.add(const Duration(minutes: 5))),
        0,
      );
    });

    test('paused and ended sessions are frozen', () {
      for (final status in [StationStatus.paused, StationStatus.ended]) {
        final clock = SessionClock(
          session: session(status: status),
          receivedAt: receivedAt,
        );
        final later = receivedAt.add(const Duration(minutes: 10));
        expect(clock.remainingSeconds(later), 5400, reason: status);
        expect(clock.playedSeconds(later), 5400, reason: status);
      }
    });

    test('local clock going backwards never adds time', () {
      final clock = SessionClock(session: session(), receivedAt: receivedAt);
      final earlier = receivedAt.subtract(const Duration(seconds: 30));
      expect(clock.remainingSeconds(earlier), 5400);
    });

    test('open mode counts up and estimates rental', () {
      final clock = SessionClock(
        session: session(
          mode: BillingMode.open,
          remaining: null,
          played: 3600,
          rental: 8000,
        ),
        receivedAt: receivedAt,
      );
      expect(clock.remainingSeconds(receivedAt), isNull);
      expect(clock.progress(receivedAt), isNull);
      final later = receivedAt.add(const Duration(minutes: 30));
      expect(clock.playedSeconds(later), 5400);
      // 90 minutes × 8000/60 = 12000.
      expect(clock.estimatedRental(later), 12000);
      expect(clock.estimatedTotal(later), 14000);
    });

    test('open estimate never drops below the server amount', () {
      final clock = SessionClock(
        session: session(
          mode: BillingMode.open,
          remaining: null,
          played: 60,
          rental: 4000,
        ),
        receivedAt: receivedAt,
      );
      expect(clock.estimatedRental(receivedAt), 4000);
    });

    test('estimateOpenRental mirrors server rounding', () {
      expect(estimateOpenRental(0, 8000), 0);
      expect(estimateOpenRental(1, 8000), 200); // 1 min → 134 → Rp200
      expect(estimateOpenRental(3600, 8000), 8000);
      expect(estimateOpenRental(3601, 7000), 7200); // 61 min → 7117 → 7200
      expect(estimateOpenRental(600, 12000, minMinutes: 30), 6000);
      expect(estimateOpenRental(16 * 60, 10000, roundingMinutes: 15), 5000);
      expect(ceilTo(7100, 100), 7100);
    });
  });

  group('ServerClock', () {
    test('offset and wall time follow the server timezone', () {
      final clock = ServerClock(
        serverTime: DateTime.utc(2026, 10, 28, 7, 30),
        receivedAt: receivedAt,
        utcOffsetMinutes: 420,
      );
      expect(clock.offset, const Duration(minutes: 47));
      final wall = clock.wallNow(receivedAt.add(const Duration(seconds: 5)));
      expect([wall.hour, wall.minute, wall.second], [14, 30, 5]);
    });
  });

  group('LiveSession from fixture', () {
    final state =
        (WsEvent.parse(
                  File(
                    'test/fixtures/ws_state_running.json',
                  ).readAsStringSync(),
                )
                as StateEvent)
            .state;
    final at = DateTime(2026);
    final view = DeviceViewState(
      device: state,
      receivedAt: at,
      phase: AppPhase.ready,
    );

    test('countdown, end time and warning threshold', () {
      final live = LiveSession.from(view, at)!;
      expect(live.isPackage, isTrue);
      expect(live.isRunning, isTrue);
      expect(live.remainingSeconds, 5400);
      expect(live.totalAmount, 44000);
      expect([live.endsWall!.hour, live.endsWall!.minute], [16, 0]);
      expect([live.startedWall.hour, live.startedWall.minute], [13, 0]);
      expect(live.isWarning, isFalse);

      // 5400 − 5100 = 300 s = warn_before_minutes (5).
      final near = LiveSession.from(
        view,
        at.add(const Duration(seconds: 5100)),
      )!;
      expect(near.isWarning, isTrue);
      expect(near.minutesLeft, 5);

      final over = LiveSession.from(view, at.add(const Duration(hours: 3)))!;
      expect(over.remainingSeconds, 0);
      expect(over.isWarning, isFalse);
    });

    test('end time is hidden while paused', () {
      final paused = LiveSession.from(
        DeviceViewState(
          device: state.copyWith(
            station: state.station!.copyWith(
              status: StationStatus.paused,
              session: state.station!.session!.copyWith(
                status: StationStatus.paused,
              ),
            ),
          ),
          receivedAt: at,
          phase: AppPhase.ready,
        ),
        at,
      )!;
      expect(paused.isPaused, isTrue);
      expect(paused.endsWall, isNull);
    });

    test('raw JSON round trip keeps the session id', () {
      final raw =
          jsonDecode(
                File('test/fixtures/ws_state_running.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      expect(
        state.station!.session!.id,
        (((raw['data'] as Map)['station'] as Map)['session'] as Map)['id'],
      );
    });
  });
}
