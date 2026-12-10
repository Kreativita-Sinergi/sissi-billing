import 'package:freezed_annotation/freezed_annotation.dart';

part 'device_api_models.freezed.dart';
part 'device_api_models.g.dart';

@freezed
abstract class RegisterRequest with _$RegisterRequest {
  const factory RegisterRequest({
    required String model,
    required String appVersion,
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

    /// Item pesanan (kind = order) — kasir menyetujuinya dengan satu klik.
    @Default(<CallItem>[]) List<CallItem> items,

    /// Paket yang diminta (kind = extend).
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

/// `DeviceCallResponse` (hanya medan yang dipakai TV).
@freezed
abstract class DeviceCall with _$DeviceCall {
  const factory DeviceCall({
    @Default('') String id,
    @Default('') String kind,
    @Default('') String message,
    @Default('') String status,
  }) = _DeviceCall;

  factory DeviceCall.fromJson(Map<String, dynamic> json) =>
      _$DeviceCallFromJson(json);
}

/// Satu input HDMI di TV (dari `TvInputManager`), dilaporkan ke server agar
/// kasir bisa memilih port tempat PlayStation tersambung.
@freezed
abstract class HdmiInput with _$HdmiInput {
  const factory HdmiInput({required String id, @Default('') String label}) =
      _HdmiInput;

  factory HdmiInput.fromJson(Map<String, dynamic> json) =>
      _$HdmiInputFromJson(json);
}

@freezed
abstract class InputsRequest with _$InputsRequest {
  const factory InputsRequest({required List<HdmiInput> inputs}) =
      _InputsRequest;

  factory InputsRequest.fromJson(Map<String, dynamic> json) =>
      _$InputsRequestFromJson(json);
}
