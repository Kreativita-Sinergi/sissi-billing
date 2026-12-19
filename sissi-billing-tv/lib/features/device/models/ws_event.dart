import 'dart:convert';

import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

/// Pesan WebSocket dari server ke TV: `{"type": ..., "data": ...}`.
sealed class WsEvent {
  const WsEvent();

  /// Mengurai satu frame teks. Pesan yang tidak dikenal → [UnknownEvent].
  static WsEvent parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return const UnknownEvent('?');
    final type = decoded['type'] as String? ?? '';
    final data = decoded['data'];
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    switch (type) {
      case 'state':
        return StateEvent(DeviceState.fromJson(map));
      case 'warning':
        return WarningEvent(
          sessionId: map['session_id'] as String? ?? '',
          stationName: map['station_name'] as String? ?? '',
          minutesLeft: (map['minutes_left'] as num?)?.toInt() ?? 0,
          remainingSeconds: (map['remaining_seconds'] as num?)?.toInt() ?? 0,
        );
      case 'timeup':
        return TimeUpEvent(
          sessionId: map['session_id'] as String? ?? '',
          stationName: map['station_name'] as String? ?? '',
          paid: map['paid'] == true,
        );
      case 'identify':
        return IdentifyEvent(map['name'] as String? ?? '');
      case 'message':
        return MessageEvent(
          text: map['text'] as String? ?? '',
          from: map['from'] as String? ?? '',
        );
      case 'open_input':
        return OpenInputEvent(map['input_id'] as String? ?? '');
      case 'station.power':
        return StationPowerEvent(
          action: map['action'] as String? ?? '',
          mode: map['mode'] as String? ?? 'hdmi_cec',
          stationCode: map['station_code'] as String? ?? '',
          id: map['id'] as String? ?? '',
          manual: map['manual'] == true,
        );
      case 'tv_control':
        final control = map['control'];
        return TvControlEvent(
          id: map['id'] as String? ?? '',
          action: map['action'] as String? ?? '',
          command: map['command'] as String? ?? '',
          control: control is Map<String, dynamic>
              ? TvControl.fromJson(control)
              : const TvControl(),
        );
      case 'unpaired':
        return UnpairedEvent(deleted: map['deleted'] == true);
      default:
        return UnknownEvent(type);
    }
  }
}

class StateEvent extends WsEvent {
  const StateEvent(this.state);
  final DeviceState state;
}

class WarningEvent extends WsEvent {
  const WarningEvent({
    required this.sessionId,
    required this.stationName,
    required this.minutesLeft,
    required this.remainingSeconds,
  });
  final String sessionId;
  final String stationName;
  final int minutesLeft;
  final int remainingSeconds;
}

class TimeUpEvent extends WsEvent {
  const TimeUpEvent({
    required this.sessionId,
    required this.stationName,
    this.paid = false,
  });
  final String sessionId;
  final String stationName;

  /// Sesi sudah lunas dibayar di muka dan langsung selesai.
  final bool paid;
}

class IdentifyEvent extends WsEvent {
  const IdentifyEvent(this.name);
  final String name;
}

/// Kasir menekan "Coba di TV": pindah ke input HDMI itu sekarang.
class OpenInputEvent extends WsEvent {
  const OpenInputEvent(this.inputId);
  final String inputId;
}

/// Perintah kontrol daya / HDMI-CEC dari kasir atau otomasi sesi.
class StationPowerEvent extends WsEvent {
  const StationPowerEvent({
    required this.action,
    required this.mode,
    this.stationCode = '',
    this.id = '',
    this.manual = false,
  });
  final String action;
  final String mode;
  final String stationCode;

  /// Terisi bila kasir menunggu hasilnya.
  final String id;
  final bool manual;
}

/// Kasir mencoba perintah TV, merekam tombol remote, atau mencari alat IR.
class TvControlEvent extends WsEvent {
  const TvControlEvent({
    required this.id,
    required this.action,
    required this.command,
    required this.control,
  });
  final String id;
  final String action;
  final String command;
  final TvControl control;
}

class MessageEvent extends WsEvent {
  const MessageEvent({required this.text, required this.from});
  final String text;
  final String from;
}

class UnpairedEvent extends WsEvent {
  const UnpairedEvent({required this.deleted});
  final bool deleted;
}

class UnknownEvent extends WsEvent {
  const UnknownEvent(this.type);
  final String type;
}
