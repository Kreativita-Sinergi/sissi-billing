import 'dart:async';
import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/config/app_config.dart';
import 'package:sissi_billing_tv/core/network/api_exception.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';
import 'package:sissi_billing_tv/features/device/services/device_info_service.dart';
import 'package:sissi_billing_tv/features/device/services/device_service.dart';
import 'package:sissi_billing_tv/features/device/services/device_socket.dart';
import 'package:sissi_billing_tv/features/tv_control/controllers/tv_control_controller.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

part 'device_controller.g.dart';

/// Otak aplikasi TV: pendaftaran, pemasangan, state layar, WebSocket dengan
/// sambung ulang bertahap, dan polling cadangan.
///
/// Setiap alur (boot, ganti server) membawa nomor [_generation]; hasil alur
/// lama yang terlambat datang diabaikan.
@Riverpod(keepAlive: true)
class DeviceController extends _$DeviceController {
  int _generation = 0;
  int _attempt = 0;
  Timer? _pollTimer;
  Timer? _reconnectTimer;
  Timer? _bootRetryTimer;
  bool _connecting = false;

  LocalStore get _store => ref.read(localStoreProvider);
  DeviceService get _api => ref.read(deviceServiceProvider);
  DeviceSocket get _socket => ref.read(deviceSocketProvider);
  TvControlController get _tv => ref.read(tvControlControllerProvider.notifier);
  AlertsController get _alerts => ref.read(alertsControllerProvider.notifier);

  @override
  DeviceViewState build() {
    ref.onDispose(_stopLink);
    Future.microtask(boot);
    return DeviceViewState(serverUrl: _store.serverUrl);
  }

  /// Mulai (ulang) seluruh alur dari server yang tersimpan.
  Future<void> boot() async {
    final gen = ++_generation;
    _stopLink();
    final server = _store.serverUrl;
    if (server == null) {
      state = state.copyWith(phase: AppPhase.connecting, serverUrl: null);
      return;
    }
    state = state.copyWith(
      serverUrl: server,
      link: LinkStatus.connecting,
      phase: state.device == null ? AppPhase.booting : state.phase,
    );
    final model = await ref.read(deviceInfoServiceProvider).model();
    if (gen != _generation) return;
    state = state.copyWith(model: model);

    try {
      if (_store.token == null) await _register(gen);
      await _refresh(gen);
    } on ApiException catch (e) {
      if (gen != _generation) return;
      state = state.copyWith(link: LinkStatus.offline);
      if (state.device == null) {
        // Belum pernah dapat state: tampilkan layar "menghubungkan", sambil
        // terus mencoba (internet / server mungkin menyala lebih lambat dari TV).
        state = state.copyWith(
          phase: AppPhase.connecting,
          setupError: e.isNetwork
              ? 'Server ${displayServer(server)} tidak terjangkau.'
              : e.message,
        );
        _bootRetryTimer = Timer(const Duration(seconds: 10), boot);
        return;
      }
    }
    if (gen != _generation) return;
    unawaited(_connect(gen));
    _pollTimer = Timer.periodic(AppConfig.pollInterval, (_) => _poll(gen));
  }

  /// Simpan server baru lalu mulai ulang. Token server lama tidak berlaku,
  /// jadi TV mendaftar ulang dan menampilkan kode pairing baru.
  Future<void> connectTo(String serverUrl) async {
    if (_store.serverUrl != serverUrl) {
      await _store.setToken(null);
      state = state.copyWith(device: null, receivedAt: null, pairCode: null);
    }
    await _store.setServerUrl(serverUrl);
    state = state.copyWith(setupError: null);
    await boot();
  }

  /// Buka layar pilih server ("Ganti Server"). Koneksi dihentikan selama
  /// layar ini terbuka supaya percobaan ulang tidak memindahkan layar.
  void openSetup() {
    _generation++;
    _stopLink();
    state = state.copyWith(phase: AppPhase.setup);
  }

  /// Kembali dari layar pilih server tanpa mengganti server.
  Future<void> cancelSetup() async {
    final device = state.device;
    state = state.copyWith(
      setupError: null,
      phase: device == null
          ? AppPhase.booting
          : (device.paired ? AppPhase.ready : AppPhase.pairing),
    );
    await boot();
  }

  /// Tarik state sekarang (mis. saat aplikasi kembali ke depan).
  Future<void> refresh() => _poll(_generation);

  // ── Alur internal ─────────────────────────────────────────────────────────

  Future<void> _register(int gen) async {
    final info = ref.read(deviceInfoServiceProvider);
    final result = await _api.register(
      model: await info.model(),
      appVersion: await info.appVersion(),
    );
    if (gen != _generation) return;
    await _store.setToken(result.token);
    state = state.copyWith(pairCode: result.pairCode);
  }

  Future<void> _refresh(int gen) async {
    try {
      final s = await _api.fetchState();
      if (gen == _generation) _apply(s);
    } on ApiException catch (e) {
      if (!e.isUnauthorized || gen != _generation) rethrow;
      await _reRegister(gen);
    }
  }

  /// Token ditolak / TV dihapus kasir: daftar ulang dan sambung ulang.
  Future<void> _reRegister(int gen) async {
    await _store.setToken(null);
    state = state.copyWith(pairCode: null);
    await _register(gen);
    final s = await _api.fetchState();
    if (gen != _generation) return;
    _apply(s);
    // Koneksi WebSocket lama memakai token lama; putuskan agar tersambung
    // ulang dengan token baru.
    await _socket.close();
  }

  void _apply(DeviceState s) {
    _tv.configure(s.tvControl);
    state = state.copyWith(
      device: s,
      receivedAt: DateTime.now(),
      phase: s.paired ? AppPhase.ready : AppPhase.pairing,
      pairCode: s.paired ? null : (s.pairCode ?? state.pairCode),
      setupError: null,
    );
  }

  Future<void> _poll(int gen) async {
    if (gen != _generation || _store.serverUrl == null) return;
    try {
      await _refresh(gen);
    } on ApiException {
      // Jaringan putus: biarkan WebSocket yang menyambung ulang.
      return;
    }
    // Pengaman: REST jalan tapi WebSocket putus tanpa percobaan sambung
    // ulang yang sedang berjalan — sambungkan sekarang.
    if (gen == _generation &&
        state.link == LinkStatus.offline &&
        !_connecting &&
        !(_reconnectTimer?.isActive ?? false)) {
      unawaited(_connect(gen));
    }
  }

  Future<void> _connect(int gen) async {
    final server = _store.serverUrl;
    final token = _store.token;
    if (gen != _generation || server == null || token == null) return;
    if (state.link != LinkStatus.online) {
      state = state.copyWith(link: LinkStatus.connecting);
    }
    _connecting = true;
    final version = await ref.read(deviceInfoServiceProvider).appVersion();
    try {
      await _socket.connect(
        deviceSocketUri(server, token, appVersion: version),
        onEvent: (event) => _onEvent(gen, event),
        onClosed: () => _onClosed(gen),
      );
    } on Object {
      _connecting = false;
      _onClosed(gen);
      return;
    }
    _connecting = false;
    if (gen != _generation) return;
    _attempt = 0;
    state = state.copyWith(link: LinkStatus.online);
    unawaited(_reportInputs());
  }

  /// Laporkan input HDMI TV ini ke server (setiap tersambung — murah, dan
  /// ikut berubah bila TV-nya diganti). Server mengabaikan daftar yang sama.
  Future<void> _reportInputs() async {
    final inputs = await ref.read(tvNativeProvider).listHdmiInputs();
    try {
      await _api.reportInputs(inputs);
    } on ApiException {
      // Server versi lama / jaringan putus: dicoba lagi saat tersambung ulang.
    }
  }

  void _onClosed(int gen) {
    if (gen != _generation) return;
    state = state.copyWith(link: LinkStatus.offline);
    const backoff = AppConfig.reconnectBackoff;
    final delay = backoff[math.min(_attempt, backoff.length - 1)];
    _attempt++;
    // Sesekali cek lewat REST: 401 di sini berarti TV sudah dihapus.
    if (_attempt == 1 || _attempt % 6 == 0) unawaited(_poll(gen));
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () => _connect(gen));
  }

  Future<void> _onEvent(int gen, WsEvent event) async {
    if (gen != _generation) return;
    switch (event) {
      case StateEvent(:final state):
        _apply(state);
      case WarningEvent(:final sessionId, :final minutesLeft):
        _alerts.warning(
          key: alertKey(sessionId, _bookedMinutes(sessionId), 'warn'),
          minutesLeft: minutesLeft,
        );
      case TimeUpEvent(:final sessionId, :final paid):
        _alerts.timeUp(
          alertKey(sessionId, _bookedMinutes(sessionId), 'timeup'),
          paid: paid,
        );
      case IdentifyEvent(:final name):
        final fallback = state.station?.name ?? state.device?.deviceName ?? '';
        _alerts.identify(name.isEmpty ? fallback : name);
      case OpenInputEvent(:final inputId):
        final ok = await ref
            .read(tvNativeProvider)
            .openHdmi(inputId: inputId.isEmpty ? null : inputId);
        if (!ok) {
          _alerts.toast('TV ini tidak bisa membuka input HDMI otomatis.');
        }
      case StationPowerEvent():
        unawaited(_onPower(event));
      case TvControlEvent(
        :final id,
        :final action,
        :final command,
        :final control,
      ):
        unawaited(
          _tv.handle(
            id: id,
            action: action,
            command: command,
            control: control,
          ),
        );
      case MessageEvent(:final text, :final from):
        _alerts.message(text, from: from);
      case UnpairedEvent(:final deleted):
        if (deleted) {
          try {
            await _reRegister(gen);
          } on ApiException {
            // Dicoba lagi lewat polling / sambung ulang.
          }
        } else {
          state = state.copyWith(phase: AppPhase.pairing);
          await _poll(gen);
        }
      case UnknownEvent():
        break;
    }
  }

  Future<void> _onPower(StationPowerEvent event) async {
    final on = event.action == 'on';
    if (event.mode != 'hdmi_cec') {
      // Dayanya lewat smart plug: server yang mengirim, TV cukup menyesuaikan.
      if (!on) {
        _alerts.toast('Mode siaga aktif · sesi berakhir.');
      } else if (!_tv.isExternal) {
        final inputId = state.device?.hdmiInputId ?? '';
        if (inputId.isNotEmpty) {
          await ref.read(tvNativeProvider).openHdmi(inputId: inputId);
        }
      }
      return;
    }
    var result = TvControlResult(id: event.id, ok: true);
    try {
      await _tv.power(on: on, manual: event.manual);
    } on TvControlException catch (e) {
      result = TvControlResult(id: event.id, ok: false, message: e.message);
    }
    // Tanpa id: perintah otomatis; kegagalannya dilaporkan sekali saja.
    if (event.id.isNotEmpty || !result.ok) await _tv.reply(result);
  }

  int _bookedMinutes(String sessionId) {
    final session = state.station?.session;
    return session != null && session.id == sessionId
        ? session.bookedMinutes
        : 0;
  }

  void _stopLink() {
    _pollTimer?.cancel();
    _reconnectTimer?.cancel();
    _bootRetryTimer?.cancel();
    _pollTimer = null;
    _reconnectTimer = null;
    _bootRetryTimer = null;
    _attempt = 0;
    unawaited(_socket.close());
  }
}
