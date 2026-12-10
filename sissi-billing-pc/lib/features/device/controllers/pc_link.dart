import 'dart:async';
import 'dart:math' as math;

import 'package:package_info_plus/package_info_plus.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/network/api_exception.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/platform/pc_native.dart';
import 'package:sissi_billing_pc/core/storage/local_store.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/device/models/ws_event.dart';
import 'package:sissi_billing_pc/features/device/services/device_service.dart';
import 'package:sissi_billing_pc/features/device/services/device_socket.dart';

/// Koneksi realtime PC ↔ server: WebSocket dengan sambung ulang bertahap,
/// polling REST cadangan, dan laporan spesifikasi.
mixin PcLink {
  LocalStore get store;
  DeviceService get api;
  DeviceSocket get socket;
  PcNative get native;
  PcViewState get view;
  set view(PcViewState value);
  bool isCurrent(int gen);
  Future<void> refresh(int gen);
  Future<void> onEvent(int gen, WsEvent event);

  int _attempt = 0;
  Timer? _pollTimer;
  Timer? _reconnectTimer;
  String? _version;

  Future<String> appVersion() async {
    if (_version != null) return _version!;
    try {
      return _version = (await PackageInfo.fromPlatform()).version;
    } on Object {
      return '';
    }
  }

  void startLink(int gen) {
    unawaited(_connect(gen));
    _pollTimer = Timer.periodic(AppConfig.pollInterval, (_) => poll(gen));
  }

  Future<void> poll(int gen) async {
    try {
      await refresh(gen);
    } on ApiException {
      if (isCurrent(gen) && !socket.isOpen) {
        view = view.copyWith(link: LinkStatus.offline);
      }
    }
  }

  Future<void> _connect(int gen) async {
    final server = store.serverUrl;
    final token = store.token;
    if (server == null || token == null || !isCurrent(gen)) return;
    try {
      await socket.connect(
        deviceSocketUri(server, token, appVersion: await appVersion()),
        onEvent: (event) => onEvent(gen, event),
        onClosed: () => _onClosed(gen),
      );
    } on Object {
      _onClosed(gen);
      return;
    }
    if (!isCurrent(gen)) return;
    _attempt = 0;
    view = view.copyWith(
      link: LinkStatus.online,
      lastContactAt: DateTime.now(),
    );
    unawaited(_reportSpecs());
  }

  Future<void> _reportSpecs() async {
    try {
      await api.reportSpecs(await native.specs());
    } on ApiException {
      // Server lama tanpa /device/specs — abaikan.
    }
  }

  void _onClosed(int gen) {
    if (!isCurrent(gen)) return;
    view = view.copyWith(link: LinkStatus.offline);
    const backoff = AppConfig.reconnectBackoff;
    final delay = backoff[math.min(_attempt, backoff.length - 1)];
    _attempt++;
    // Sesekali cek lewat REST: 401 di sini berarti PC sudah dihapus.
    if (_attempt == 1 || _attempt % 6 == 0) unawaited(poll(gen));
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () => _connect(gen));
  }

  void stopLink() {
    _pollTimer?.cancel();
    _reconnectTimer?.cancel();
    _pollTimer = _reconnectTimer = null;
    _attempt = 0;
    unawaited(socket.close());
  }
}
