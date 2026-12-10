import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_pc/features/device/models/ws_event.dart';
import 'package:web_socket_channel/io.dart';

part 'device_socket.g.dart';

/// Satu koneksi WebSocket perangkat. Sambung ulang diatur controller.
class DeviceSocket {
  IOWebSocketChannel? _channel;

  /// Membuka koneksi; selesai setelah handshake berhasil (atau melempar).
  /// Event berikutnya dikirim ke [onEvent]; [onClosed] dipanggil sekali saat
  /// koneksi putus karena sebab apa pun.
  Future<void> connect(
    Uri uri, {
    required void Function(WsEvent event) onEvent,
    required void Function() onClosed,
  }) async {
    await close();
    final channel = IOWebSocketChannel.connect(
      uri,
      pingInterval: const Duration(seconds: 20),
      connectTimeout: const Duration(seconds: 8),
    );
    _channel = channel;
    try {
      await channel.ready;
    } on Object {
      // Handshake gagal (server mati): jangan simpan channel ini. Menutupnya
      // nanti lewat close() menggantung selamanya — dan itu dulu membuat perangkat
      // berhenti menyambung ulang setelah server restart.
      if (identical(_channel, channel)) _channel = null;
      rethrow;
    }
    var closed = false;
    void done() {
      if (closed) return;
      closed = true;
      if (identical(_channel, channel)) _channel = null;
      onClosed();
    }

    channel.stream.listen(
      (frame) {
        if (frame is! String) return;
        try {
          onEvent(WsEvent.parse(frame));
        } on Object {
          // Frame rusak diabaikan; state lengkap akan datang lagi.
        }
      },
      onError: (_) => done(),
      onDone: done,
      cancelOnError: true,
    );
  }

  bool get isOpen => _channel != null;

  Future<void> close() async {
    final channel = _channel;
    _channel = null;
    // Koneksi setengah mati tidak pernah menyelesaikan close handshake.
    await channel?.sink.close().timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
  }
}

@Riverpod(keepAlive: true)
DeviceSocket deviceSocket(Ref ref) {
  final socket = DeviceSocket();
  ref.onDispose(socket.close);
  return socket;
}
