import 'dart:convert';

import 'package:sissi_billing_pc/features/device/models/device_state.dart';

/// Pesan WebSocket dari server ke PC: `{"type": ..., "data": ...}`.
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
          minutesLeft: (map['minutes_left'] as num?)?.toInt() ?? 0,
        );
      case 'timeup':
        return TimeUpEvent(sessionId: map['session_id'] as String? ?? '');
      case 'identify':
        return IdentifyEvent(map['name'] as String? ?? '');
      case 'message':
        return MessageEvent(
          text: map['text'] as String? ?? '',
          from: map['from'] as String? ?? '',
        );
      case 'command':
        return CommandEvent(
          command: PcCommand.parse(map['command'] as String? ?? ''),
          from: map['from'] as String? ?? '',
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
  const WarningEvent({required this.sessionId, required this.minutesLeft});
  final String sessionId;
  final int minutesLeft;
}

class TimeUpEvent extends WsEvent {
  const TimeUpEvent({required this.sessionId});
  final String sessionId;
}

class IdentifyEvent extends WsEvent {
  const IdentifyEvent(this.name);
  final String name;
}

class MessageEvent extends WsEvent {
  const MessageEvent({required this.text, required this.from});
  final String text;
  final String from;
}

/// Perintah jarak jauh dari kasir.
enum PcCommand {
  lock,
  unlock,
  restart,
  shutdown,
  logoff,
  unknown;

  static PcCommand parse(String raw) =>
      PcCommand.values.where((c) => c.name == raw).firstOrNull ??
      PcCommand.unknown;
}

class CommandEvent extends WsEvent {
  const CommandEvent({required this.command, required this.from});
  final PcCommand command;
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
