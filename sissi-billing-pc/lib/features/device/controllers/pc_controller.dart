import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_pc/core/network/api_exception.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/platform/pc_native.dart';
import 'package:sissi_billing_pc/core/storage/local_store.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_events.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_link.dart';
import 'package:sissi_billing_pc/features/device/models/device_api_models.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/device/services/device_service.dart';
import 'package:sissi_billing_pc/features/device/services/device_socket.dart';

part 'pc_controller.g.dart';

/// Otak aplikasi PC: daftar, pasang, state, potret offline. Koneksi realtime
/// ada di [PcLink], pesan & perintah kasir di [PcEvents].
@Riverpod(keepAlive: true)
class PcController extends _$PcController with PcEvents, PcLink {
  int _generation = 0;
  Timer? _bootRetryTimer;
  String? _sessionId;

  LocalStore get _store => ref.read(localStoreProvider);
  @override
  LocalStore get store => _store;
  @override
  DeviceService get api => ref.read(deviceServiceProvider);
  // Disimpan saat build: onDispose tidak boleh memakai ref (Riverpod 3).
  late DeviceSocket _socket;
  @override
  DeviceSocket get socket => _socket;
  @override
  PcNative get native => ref.read(pcNativeProvider);
  @override
  PcViewState get view => state;
  @override
  set view(PcViewState value) => state = value;
  @override
  bool isCurrent(int gen) => gen == _generation;

  @override
  PcViewState build() {
    _socket = ref.read(deviceSocketProvider);
    ref.onDispose(_stop);
    // Potret terakhir: PC yang dinyalakan saat server mati tetap tahu sesinya.
    final snap = _store.snapshot;
    _sessionId = snap?.state.station?.session?.id;
    Future.microtask(boot);
    return PcViewState(
      serverUrl: _store.serverUrl,
      device: snap?.state,
      receivedAt: snap?.receivedAt,
      lastContactAt: snap?.receivedAt,
      pairCode: snap?.state.pairCode,
    );
  }

  Future<void> boot() async {
    final gen = ++_generation;
    _stop();
    final server = _store.serverUrl;
    if (server == null) return;
    state = state.copyWith(serverUrl: server, link: LinkStatus.connecting);
    try {
      if (_store.token == null) await _register(gen);
      await refresh(gen);
    } on ApiException catch (e) {
      if (gen != _generation) return;
      state = state.copyWith(
        link: LinkStatus.offline,
        error: e.isNetwork
            ? 'Server ${displayServer(server)} tidak terjangkau.'
            : e.message,
      );
      _bootRetryTimer = Timer(const Duration(seconds: 10), boot);
      return;
    }
    if (gen == _generation) startLink(gen);
  }

  /// Ganti server (layar admin). Token lama dibuang → kode pairing baru.
  Future<void> changeServer(String url) async {
    await _store.setServerUrl(url);
    _sessionId = null;
    state = PcViewState(serverUrl: url);
    await boot();
  }

  Future<void> _register(int gen) async {
    final specs = await native.specs();
    final result = await api.register(
      model: specs.hostname.isEmpty ? 'PC Windows' : specs.hostname,
      appVersion: await appVersion(),
      specs: specs,
    );
    if (gen != _generation) return;
    await _store.setToken(result.token);
    state = state.copyWith(pairCode: result.pairCode);
  }

  /// Tarik state; 401 = PC dihapus di kasir → daftar ulang dengan kode baru.
  @override
  Future<void> refresh(int gen) async {
    try {
      final device = await api.fetchState();
      if (gen == _generation) apply(device);
    } on ApiException catch (e) {
      if (!e.isUnauthorized) rethrow;
      await _store.setToken(null);
      await _register(gen);
      final device = await api.fetchState();
      if (gen == _generation) apply(device);
    }
  }

  @override
  Future<void> reRegister() async {
    await _store.setToken(null);
    await boot();
  }

  /// Terapkan state baru dari server dan simpan sebagai potret offline.
  @override
  void apply(DeviceState device) {
    final now = DateTime.now();
    final session = device.station?.session;
    // Sesi baru → kunci manual kasir selesai. Ada sesi → mode perawatan selesai.
    final newSession = session != null && session.id != _sessionId;
    _sessionId = session?.id;
    state = state.copyWith(
      device: device,
      receivedAt: now,
      lastContactAt: now,
      pairCode: device.pairCode ?? state.pairCode,
      error: null,
      manualLock: !newSession && state.manualLock,
      maintenanceUnlock: session == null && state.maintenanceUnlock,
    );
    unawaited(_store.saveSnapshot(device, now));
  }

  /// Panggil kasir / pesan makanan / minta tambah waktu. null = berhasil.
  Future<String?> call(
    CallKind kind,
    String message, {
    List<CallItem> items = const [],
    String? packageId,
  }) async {
    try {
      await api.sendCall(kind, message, items: items, packageId: packageId);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void _stop() {
    _bootRetryTimer?.cancel();
    _bootRetryTimer = null;
    stopLink();
  }
}
