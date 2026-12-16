import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/config/app_config.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Kejadian dari server, mis. `session.warning`, `call.created`.
typedef RealtimeEvent = ({String type, Json data});

@immutable
class RealtimeState {
  const RealtimeState({
    this.connected = false,
    this.loaded = false,
    this.stations = const {},
    this.openCalls = const [],
  });
  final bool connected;
  final bool loaded;
  final Map<String, Station> stations;
  final List<DeviceCall> openCalls;

  /// Urut `sort_order` lalu kode.
  List<Station> get sorted => stations.values.toList()
    ..sort((a, b) {
      final c = a.sortOrder.compareTo(b.sortOrder);
      return c != 0 ? c : a.code.compareTo(b.code);
    });

  int get endedCount =>
      stations.values.where((s) => s.status == 'ended').length;

  RealtimeState copyWith({
    bool? connected,
    bool? loaded,
    Map<String, Station>? stations,
    List<DeviceCall>? openCalls,
  }) => RealtimeState(
    connected: connected ?? this.connected,
    loaded: loaded ?? this.loaded,
    stations: stations ?? this.stations,
    openCalls: openCalls ?? this.openCalls,
  );
}

final realtimeProvider = NotifierProvider<Realtime, RealtimeState>(
  Realtime.new,
);

/// Satu koneksi WebSocket selama login: keadaan semua stasiun + panggilan TV.
class Realtime extends Notifier<RealtimeState> {
  final _events = StreamController<RealtimeEvent>.broadcast();
  WebSocketChannel? _socket;
  Timer? _retry;
  Timer? _resync;
  int _attempt = 0;
  bool _wanted = false;
  bool _disposed = false;

  Stream<RealtimeEvent> get events => _events.stream;

  @override
  RealtimeState build() {
    ref.onDispose(() {
      _disposed = true;
      disconnect();
      unawaited(_events.close());
    });
    return const RealtimeState();
  }

  void connect() {
    if (_wanted) return;
    _wanted = true;
    _attempt = 0;
    _open();
    unawaited(refresh());
    // Sinkron ulang tiap menit: harga per jam bisa berganti dan argo perlu
    // angka server terbaru.
    _resync = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(refresh()),
    );
  }

  /// Aplikasi ke latar / logout. Keadaan terakhir dibiarkan.
  void disconnect() {
    _wanted = false;
    _retry?.cancel();
    _resync?.cancel();
    final s = _socket;
    _socket = null;
    unawaited(s?.sink.close());
    if (!_disposed) state = state.copyWith(connected: false);
  }

  void _open() {
    final auth = ref.read(authProvider);
    final token = auth.token;
    if (token == null) return;
    final ws = WebSocketChannel.connect(
      monitorSocketUri(auth.serverUrl, token),
    );
    _socket = ws;
    ws.ready.then((_) {
      if (_socket != ws || _disposed) return;
      _attempt = 0;
      state = state.copyWith(connected: true);
      unawaited(refreshCalls());
    }, onError: (_) {});
    ws.stream.listen(
      (raw) {
        if (_socket == ws && raw is String) onMessage(raw);
      },
      onError: (_) {},
      onDone: () {
        if (_socket != ws || _disposed) return;
        _socket = null;
        state = state.copyWith(connected: false);
        if (!_wanted) return;
        const steps = AppConfig.reconnectBackoff;
        final wait = steps[_attempt.clamp(0, steps.length - 1)];
        _attempt++;
        _retry = Timer(wait, () {
          if (_wanted) _open();
        });
      },
    );
  }

  @visibleForTesting
  void onMessage(String raw) {
    final Json msg;
    try {
      msg = jsonDecode(raw) as Json;
    } on Object {
      return;
    }
    final type = msg['type'];
    final data = msg['data'];
    if (type is! String) return;
    final map = data is Map
        ? data.cast<String, dynamic>()
        : <String, dynamic>{};
    switch (type) {
      case 'hello':
        _setStations(_parse(map['stations']));
      case 'stations.snapshot':
        _setStations(_parse(data));
      case 'station.updated':
        apply(Station.fromJson(map));
      case 'call.created':
        final call = DeviceCall.fromJson(map);
        state = state.copyWith(
          openCalls: [call, ...state.openCalls.where((c) => c.id != call.id)],
        );
      case 'call.updated':
        removeCall(map['id'] as String? ?? '');
    }
    _events.add((type: type, data: map));
  }

  List<Station> _parse(Object? data) => [
    for (final e in (data as List<dynamic>?) ?? const <dynamic>[])
      Station.fromJson((e as Map).cast<String, dynamic>()),
  ];

  void _setStations(List<Station> list) {
    if (list.isNotEmpty) syncServerClock(list.first.serverTime);
    state = state.copyWith(
      loaded: true,
      stations: {for (final s in list) s.id: s},
    );
  }

  /// Terapkan hasil aksi langsung tanpa menunggu pesan WebSocket.
  void apply(Station s) {
    syncServerClock(s.serverTime);
    state = state.copyWith(stations: {...state.stations, s.id: s});
  }

  void removeCall(String id) => state = state.copyWith(
    openCalls: state.openCalls.where((c) => c.id != id).toList(),
  );

  Future<void> refresh() async {
    try {
      final list = await ref
          .read(apiProvider)
          .list('/stations', Station.fromJson);
      if (!_disposed) _setStations(list);
    } on Object {
      // koneksi putus: WebSocket yang menyambung ulang
    }
  }

  Future<void> refreshCalls() async {
    try {
      final list = await ref
          .read(apiProvider)
          .list('/calls', DeviceCall.fromJson, params: {'status': 'open'});
      if (!_disposed) state = state.copyWith(openCalls: list);
    } on Object {
      // abaikan
    }
  }
}
