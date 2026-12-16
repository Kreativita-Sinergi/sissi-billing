// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_control.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TvControl _$TvControlFromJson(Map<String, dynamic> json) => _TvControl(
  mode: json['mode'] as String? ?? TvMode.android,
  host: json['host'] as String? ?? '',
  token: json['token'] as String? ?? '',
  psPort: (json['ps_port'] as num?)?.toInt() ?? 0,
  stbPort: (json['stb_port'] as num?)?.toInt() ?? 0,
  powerToggle: json['power_toggle'] as bool? ?? false,
  wakeDelaySec: (json['wake_delay_sec'] as num?)?.toInt() ?? 8,
  commands:
      (json['commands'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(
          k,
          (e as List<dynamic>)
              .map((e) => TvStep.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
      ) ??
      const <String, List<TvStep>>{},
);

Map<String, dynamic> _$TvControlToJson(_TvControl instance) =>
    <String, dynamic>{
      'mode': instance.mode,
      'host': instance.host,
      'token': instance.token,
      'ps_port': instance.psPort,
      'stb_port': instance.stbPort,
      'power_toggle': instance.powerToggle,
      'wake_delay_sec': instance.wakeDelaySec,
      'commands': instance.commands.map(
        (k, e) => MapEntry(k, e.map((e) => e.toJson()).toList()),
      ),
    };

_TvStep _$TvStepFromJson(Map<String, dynamic> json) => _TvStep(
  code: json['code'] as String? ?? '',
  method: json['method'] as String? ?? 'GET',
  url: json['url'] as String? ?? '',
  body: json['body'] as String? ?? '',
  delayMs: (json['delay_ms'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$TvStepToJson(_TvStep instance) => <String, dynamic>{
  'code': instance.code,
  'method': instance.method,
  'url': instance.url,
  'body': instance.body,
  'delay_ms': instance.delayMs,
};

_TvControlResult _$TvControlResultFromJson(Map<String, dynamic> json) =>
    _TvControlResult(
      id: json['id'] as String? ?? '',
      ok: json['ok'] as bool,
      message: json['message'] as String? ?? '',
      code: json['code'] as String? ?? '',
      devices:
          (json['devices'] as List<dynamic>?)
              ?.map((e) => TvFoundDevice.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <TvFoundDevice>[],
    );

Map<String, dynamic> _$TvControlResultToJson(_TvControlResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'ok': instance.ok,
      'message': instance.message,
      'code': instance.code,
      'devices': instance.devices.map((e) => e.toJson()).toList(),
    };

_TvFoundDevice _$TvFoundDeviceFromJson(Map<String, dynamic> json) =>
    _TvFoundDevice(
      host: json['host'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );

Map<String, dynamic> _$TvFoundDeviceToJson(_TvFoundDevice instance) =>
    <String, dynamic>{'host': instance.host, 'name': instance.name};
