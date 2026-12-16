import 'package:freezed_annotation/freezed_annotation.dart';

part 'tv_control.freezed.dart';
part 'tv_control.g.dart';

/// Cara TV dipindah antara PlayStation dan layar billing.
abstract final class TvMode {
  /// Aplikasi terpasang di Android TV yang punya port HDMI sendiri.
  static const android = '';
  static const broadlink = 'broadlink';
  static const http = 'http';
  static const cec = 'cec';
  static const manual = 'manual';
}

abstract final class TvCommand {
  static const ps = 'ps';
  static const billing = 'billing';
  static const on = 'on';
  static const off = 'off';

  static String label(String command) => switch (command) {
    ps => 'Pindah ke PlayStation',
    billing => 'Kembali ke billing',
    on => 'Nyalakan TV',
    off => 'Matikan TV',
    _ => command,
  };
}

/// Pengaturan kontrol TV dari kasir. Dijalankan aplikasi ini, bukan server:
/// hanya perangkat di jaringan rental yang bisa menjangkau alat IR.
@freezed
abstract class TvControl with _$TvControl {
  const factory TvControl({
    @Default(TvMode.android) String mode,
    @Default('') String host,
    @Default('') String token,
    @Default(0) int psPort,
    @Default(0) int stbPort,
    @Default(false) bool powerToggle,
    @Default(8) int wakeDelaySec,
    @Default(<String, List<TvStep>>{}) Map<String, List<TvStep>> commands,
  }) = _TvControl;

  const TvControl._();

  factory TvControl.fromJson(Map<String, dynamic> json) =>
      _$TvControlFromJson(json);

  /// Layar TV dipindah lewat alat / kabel, bukan oleh Android di perangkat ini.
  bool get isExternal =>
      mode == TvMode.broadlink || mode == TvMode.http || mode == TvMode.cec;
}

@freezed
abstract class TvStep with _$TvStep {
  const factory TvStep({
    @Default('') String code,
    @Default('GET') String method,
    @Default('') String url,
    @Default('') String body,
    @Default(0) int delayMs,
  }) = _TvStep;

  factory TvStep.fromJson(Map<String, dynamic> json) => _$TvStepFromJson(json);
}

/// Jawaban untuk kasir (`PUT /device/tv-control/result`).
@freezed
abstract class TvControlResult with _$TvControlResult {
  const factory TvControlResult({
    @Default('') String id,
    required bool ok,
    @Default('') String message,
    @Default('') String code,
    @Default(<TvFoundDevice>[]) List<TvFoundDevice> devices,
  }) = _TvControlResult;

  factory TvControlResult.fromJson(Map<String, dynamic> json) =>
      _$TvControlResultFromJson(json);
}

@freezed
abstract class TvFoundDevice with _$TvFoundDevice {
  const factory TvFoundDevice({
    @Default('') String host,
    @Default('') String name,
  }) = _TvFoundDevice;

  factory TvFoundDevice.fromJson(Map<String, dynamic> json) =>
      _$TvFoundDeviceFromJson(json);
}

/// Kegagalan yang pesannya boleh langsung ditampilkan ke kasir.
class TvControlException implements Exception {
  const TvControlException(this.message);
  final String message;

  @override
  String toString() => message;
}
