// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_api_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PcSpecs _$PcSpecsFromJson(Map<String, dynamic> json) => _PcSpecs(
  hostname: json['hostname'] as String? ?? '',
  os: json['os'] as String? ?? '',
  cpu: json['cpu'] as String? ?? '',
  ramGb: (json['ram_gb'] as num?)?.toDouble() ?? 0,
  gpu: json['gpu'] as String? ?? '',
  mac: json['mac'] as String? ?? '',
);

Map<String, dynamic> _$PcSpecsToJson(_PcSpecs instance) => <String, dynamic>{
  'hostname': instance.hostname,
  'os': instance.os,
  'cpu': instance.cpu,
  'ram_gb': instance.ramGb,
  'gpu': instance.gpu,
  'mac': instance.mac,
};

_RegisterRequest _$RegisterRequestFromJson(Map<String, dynamic> json) =>
    _RegisterRequest(
      model: json['model'] as String,
      appVersion: json['app_version'] as String,
      kind: json['kind'] as String? ?? 'pc',
      specs: json['specs'] == null
          ? null
          : PcSpecs.fromJson(json['specs'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$RegisterRequestToJson(_RegisterRequest instance) =>
    <String, dynamic>{
      'model': instance.model,
      'app_version': instance.appVersion,
      'kind': instance.kind,
      'specs': instance.specs?.toJson(),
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
  status: json['status'] as String? ?? '',
);

Map<String, dynamic> _$DeviceCallToJson(_DeviceCall instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': instance.kind,
      'status': instance.status,
    };
