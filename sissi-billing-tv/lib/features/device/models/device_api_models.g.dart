// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_api_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RegisterRequest _$RegisterRequestFromJson(Map<String, dynamic> json) =>
    _RegisterRequest(
      model: json['model'] as String,
      appVersion: json['app_version'] as String,
    );

Map<String, dynamic> _$RegisterRequestToJson(_RegisterRequest instance) =>
    <String, dynamic>{
      'model': instance.model,
      'app_version': instance.appVersion,
    };

_RegisterResult _$RegisterResultFromJson(Map<String, dynamic> json) =>
    _RegisterResult(
      deviceId: json['device_id'] as String,
      token: json['token'] as String,
      pairCode: json['pair_code'] as String,
    );

Map<String, dynamic> _$RegisterResultToJson(_RegisterResult instance) =>
    <String, dynamic>{
      'device_id': instance.deviceId,
      'token': instance.token,
      'pair_code': instance.pairCode,
    };

_CallRequest _$CallRequestFromJson(Map<String, dynamic> json) => _CallRequest(
  kind: $enumDecode(_$CallKindEnumMap, json['kind']),
  message: json['message'] as String? ?? '',
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => CallItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <CallItem>[],
  packageId: json['package_id'] as String?,
);

Map<String, dynamic> _$CallRequestToJson(_CallRequest instance) =>
    <String, dynamic>{
      'kind': _$CallKindEnumMap[instance.kind]!,
      'message': instance.message,
      'items': instance.items.map((e) => e.toJson()).toList(),
      'package_id': instance.packageId,
    };

const _$CallKindEnumMap = {
  CallKind.help: 'help',
  CallKind.order: 'order',
  CallKind.extend: 'extend',
  CallKind.other: 'other',
};

_CallItem _$CallItemFromJson(Map<String, dynamic> json) => _CallItem(
  productId: json['product_id'] as String,
  qty: (json['qty'] as num).toInt(),
);

Map<String, dynamic> _$CallItemToJson(_CallItem instance) => <String, dynamic>{
  'product_id': instance.productId,
  'qty': instance.qty,
};

_DeviceCall _$DeviceCallFromJson(Map<String, dynamic> json) => _DeviceCall(
  id: json['id'] as String? ?? '',
  kind: json['kind'] as String? ?? '',
  message: json['message'] as String? ?? '',
  status: json['status'] as String? ?? '',
);

Map<String, dynamic> _$DeviceCallToJson(_DeviceCall instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': instance.kind,
      'message': instance.message,
      'status': instance.status,
    };

_HdmiInput _$HdmiInputFromJson(Map<String, dynamic> json) =>
    _HdmiInput(id: json['id'] as String, label: json['label'] as String? ?? '');

Map<String, dynamic> _$HdmiInputToJson(_HdmiInput instance) =>
    <String, dynamic>{'id': instance.id, 'label': instance.label};

_InputsRequest _$InputsRequestFromJson(Map<String, dynamic> json) =>
    _InputsRequest(
      inputs: (json['inputs'] as List<dynamic>)
          .map((e) => HdmiInput.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$InputsRequestToJson(_InputsRequest instance) =>
    <String, dynamic>{
      'inputs': instance.inputs.map((e) => e.toJson()).toList(),
    };
