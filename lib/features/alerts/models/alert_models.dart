import 'package:freezed_annotation/freezed_annotation.dart';

part 'alert_models.freezed.dart';

enum ToastTone { success, info, error }

@freezed
abstract class AlertsState with _$AlertsState {
  const factory AlertsState({
    /// Peringatan dari server (`warning`) — sorotan sementara.
    WarningAlert? warning,

    /// Nama besar yang dikedipkan (`identify`).
    String? identifyName,
    MessageAlert? message,
    ToastAlert? toast,
  }) = _AlertsState;
}

@freezed
abstract class WarningAlert with _$WarningAlert {
  const factory WarningAlert({required int id, required int minutesLeft}) =
      _WarningAlert;
}

@freezed
abstract class MessageAlert with _$MessageAlert {
  const factory MessageAlert({
    required int id,
    required String text,
    @Default('') String from,
  }) = _MessageAlert;
}

@freezed
abstract class ToastAlert with _$ToastAlert {
  const factory ToastAlert({
    required int id,
    required String text,
    @Default(ToastTone.info) ToastTone tone,
  }) = _ToastAlert;
}
