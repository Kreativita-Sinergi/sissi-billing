import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/session_clock.dart';

part 'pc_view_state.freezed.dart';

/// Status koneksi ke server.
enum LinkStatus { connecting, online, offline }

/// Pesan sementara di layar (pesan kasir, kenali PC, peringatan).
@freezed
abstract class PcNotice with _$PcNotice {
  const factory PcNotice({
    required String title,
    @Default('') String body,
    @Default(false) bool urgent,
    required DateTime until,
  }) = _PcNotice;
}

@freezed
abstract class PcViewState with _$PcViewState {
  const factory PcViewState({
    @Default(LinkStatus.connecting) LinkStatus link,
    String? serverUrl,

    /// `state` terakhir dari server (atau dari potret tersimpan saat boot offline).
    DeviceState? device,

    /// `DateTime.now()` lokal saat [device] diterima.
    DateTime? receivedAt,

    /// Kontak terakhir yang berhasil dengan server (WS/REST).
    DateTime? lastContactAt,
    String? pairCode,

    /// Kasir menekan "Kunci" — berlaku sampai sesi berikutnya / "Buka".
    @Default(false) bool manualLock,

    /// Kasir menekan "Buka untuk perawatan" (stasiun tanpa sesi).
    @Default(false) bool maintenanceUnlock,
    PcNotice? notice,
    String? error,
  }) = _PcViewState;

  const PcViewState._();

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
