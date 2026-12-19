import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/network/api_exception.dart';
import 'package:sissi_billing_tv/core/network/api_response.dart';
import 'package:sissi_billing_tv/core/network/dio_client.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';
import 'package:sissi_billing_tv/features/device/models/device_api_models.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/services/device_api.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

part 'device_service.g.dart';

/// Akses REST perangkat. Alamat server & token dibaca dari [LocalStore] pada
/// setiap panggilan, jadi mengganti server tidak perlu membangun ulang apa pun.
class DeviceService {
  DeviceService(this._store);

  final LocalStore _store;
  DeviceApi? _api;
  String? _apiServer;

  DeviceApi get _client {
    final server = _store.serverUrl;
    if (server == null) {
      throw const ApiException('Server belum diatur.', isNetwork: true);
    }
    if (_api == null || _apiServer != server) {
      _api = DeviceApi(buildDio(server, tokenReader: () => _store.token));
      _apiServer = server;
    }
    return _api!;
  }

  Future<T> _unwrap<T>(Future<ApiResponse<T>> Function() call) async {
    try {
      final res = await call();
      final data = res.data;
      if (!res.status || data == null) {
        throw ApiException(
          res.message.isEmpty ? 'Permintaan gagal.' : res.message,
        );
      }
      return data;
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<RegisterResult> register({
    required String model,
    required String appVersion,
  }) => _unwrap(
    () => _client.register(
      RegisterRequest(model: model, appVersion: appVersion),
    ),
  );

  Future<DeviceState> fetchState() => _unwrap(() => _client.state());

  /// Unduh gambar background upload versi [version].
  Future<Uint8List> fetchTvBackground(int version) async {
    try {
      return Uint8List.fromList(await _client.tvBackground(version));
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> reportInputs(List<HdmiInput> inputs) async {
    try {
      await _client.reportInputs(InputsRequest(inputs: inputs));
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> reportTvControl(TvControlResult result) async {
    try {
      await _client.reportTvControl(result);
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<DeviceCall> sendCall(
    CallKind kind,
    String message, {
    List<CallItem> items = const [],
    String? packageId,
  }) => _unwrap(
    () => _client.sendCall(
      CallRequest(
        kind: kind,
        message: message,
        items: items,
        packageId: packageId,
      ),
    ),
  );
}

@Riverpod(keepAlive: true)
DeviceService deviceService(Ref ref) =>
    DeviceService(ref.watch(localStoreProvider));
