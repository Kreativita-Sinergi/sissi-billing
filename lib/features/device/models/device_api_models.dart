import 'package:freezed_annotation/freezed_annotation.dart';

part 'device_api_models.freezed.dart';
part 'device_api_models.g.dart';

/// Spesifikasi PC yang dilaporkan ke kasir.
@freezed
abstract class PcSpecs with _$PcSpecs {
  const factory PcSpecs({
    @Default('') String hostname,
    @Default('') String os,
    @Default('') String cpu,
    @Default(0) double ramGb,
    @Default('') String gpu,
    @Default('') String mac,
  }) = _PcSpecs;

  factory PcSpecs.fromJson(Map<String, dynamic> json) =>
      _$PcSpecsFromJson(json);
}

@freezed
abstract class RegisterRequest with _$RegisterRequest {
  const factory RegisterRequest({
    required String model,
    required String appVersion,
    @Default('pc') String kind,
    PcSpecs? specs,
  }) = _RegisterRequest;

  factory RegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestFromJson(json);
}

@freezed
abstract class RegisterResult with _$RegisterResult {
  const factory RegisterResult({
    required String deviceId,
    required String token,
    required String pairCode,
  }) = _RegisterResult;

  factory RegisterResult.fromJson(Map<String, dynamic> json) =>
      _$RegisterResultFromJson(json);
}

/// Jenis panggilan ke kasir (`POST /device/call`).
enum CallKind { help, order, extend, other }

@freezed
abstract class CallRequest with _$CallRequest {
  const factory CallRequest({
    required CallKind kind,
    @Default('') String message,
    @Default(<CallItem>[]) List<CallItem> items,
    String? packageId,
  }) = _CallRequest;

  factory CallRequest.fromJson(Map<String, dynamic> json) =>
      _$CallRequestFromJson(json);
}

@freezed
abstract class CallItem with _$CallItem {
  const factory CallItem({required String productId, required int qty}) =
      _CallItem;

  factory CallItem.fromJson(Map<String, dynamic> json) =>
      _$CallItemFromJson(json);
}

@freezed
abstract class DeviceCall with _$DeviceCall {
  const factory DeviceCall({
    @Default('') String id,
    @Default('') String kind,
    @Default('') String status,
  }) = _DeviceCall;

  factory DeviceCall.fromJson(Map<String, dynamic> json) =>
      _$DeviceCallFromJson(json);
}
