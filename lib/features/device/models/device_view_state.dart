import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/session_clock.dart';

part 'device_view_state.freezed.dart';

/// Layar mana yang harus tampil.
/// `connecting` = server belum terjangkau (TV terus mencoba ulang).
/// `setup` = pilih server (dibuka manual lewat "Ganti Server").
enum AppPhase { booting, connecting, setup, pairing, ready }

/// Status koneksi realtime ke server.
enum LinkStatus { connecting, online, offline }

@freezed
abstract class DeviceViewState with _$DeviceViewState {
  const factory DeviceViewState({
    @Default(AppPhase.booting) AppPhase phase,
    @Default(LinkStatus.connecting) LinkStatus link,
    String? serverUrl,

    /// `state` terakhir dari server.
    DeviceState? device,

    /// `DateTime.now()` lokal saat [device] diterima.
    DateTime? receivedAt,
    String? pairCode,
    String? model,

    /// Pesan untuk layar Setup (mis. server tidak terjangkau).
    String? setupError,
  }) = _DeviceViewState;

  const DeviceViewState._();

  Station? get station => device?.station;

  ServerClock? get clock {
    final d = device;
    final at = receivedAt;
    if (d == null || at == null) return null;
    return ServerClock(
      serverTime: d.serverTime,
      receivedAt: at,
      utcOffsetMinutes: d.serverUtcOffsetMinutes,
    );
  }

  SessionClock? get sessionClock {
    final session = station?.session;
    final at = receivedAt;
    if (session == null || at == null) return null;
    return SessionClock(session: session, receivedAt: at);
  }
}
