import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/setup/models/discovered_server.dart';
import 'package:sissi_billing_tv/features/setup/services/discovery_service.dart';

part 'setup_controller.freezed.dart';
part 'setup_controller.g.dart';

@freezed
abstract class SetupState with _$SetupState {
  const factory SetupState({
    @Default(false) bool searching,
    @Default(<DiscoveredServer>[]) List<DiscoveredServer> servers,
    @Default('') String manualInput,
    @Default(false) bool connecting,
    String? error,
  }) = _SetupState;
}

@riverpod
class SetupController extends _$SetupController {
  StreamSubscription<DiscoveredServer>? _sub;

  @override
  SetupState build() {
    ref.onDispose(() => _sub?.cancel());
    final stored = ref.read(localStoreProvider).serverUrl;
    Future.microtask(discover);
    return SetupState(
      manualInput: stored == null ? '' : displayServer(stored),
    );
  }

  Future<void> discover() async {
    await _sub?.cancel();
    state = state.copyWith(searching: true, servers: const [], error: null);
    final done = Completer<void>();
    _sub = ref
        .read(discoveryServiceProvider)
        .discover()
        .listen(
          (server) {
            if (!ref.mounted) return;
            state = state.copyWith(servers: [...state.servers, server]);
          },
          onError: (Object _) {},
          onDone: done.complete,
          cancelOnError: false,
        );
    await done.future;
    if (!ref.mounted) return;
    state = state.copyWith(searching: false);
  }

  void type(String char) {
    if (state.manualInput.length >= 64) return;
    state = state.copyWith(manualInput: state.manualInput + char, error: null);
  }

  void backspace() {
    final text = state.manualInput;
    if (text.isEmpty) return;
    state = state.copyWith(
      manualInput: text.substring(0, text.length - 1),
      error: null,
    );
  }

  void clearInput() => state = state.copyWith(manualInput: '', error: null);

  /// Isi alamat sekaligus (dari keyboard di layar Android, mis. nama domain).
  void setInput(String text) => state = state.copyWith(
    manualInput: text.trim().length > 64
        ? text.trim().substring(0, 64)
        : text.trim(),
    error: null,
  );

  Future<void> connectManual() async {
    final url = normalizeServerUrl(state.manualInput);
    if (url == null) {
      state = state.copyWith(
        error: 'Alamat tidak valid. Contoh: 192.168.1.10:8080',
      );
      return;
    }
    await connect(url);
  }

  Future<void> connect(String url) async {
    if (state.connecting) return;
    state = state.copyWith(connecting: true, error: null);
    final ok = await ref.read(discoveryServiceProvider).probe(url);
    if (!ref.mounted) return;
    if (!ok) {
      state = state.copyWith(
        connecting: false,
        error: 'Tidak dapat terhubung ke ${displayServer(url)}.',
      );
      return;
    }
    await ref.read(deviceControllerProvider.notifier).connectTo(url);
    if (ref.mounted) state = state.copyWith(connecting: false);
  }
}
