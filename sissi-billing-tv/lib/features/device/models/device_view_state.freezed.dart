// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_view_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeviceViewState {

 AppPhase get phase; LinkStatus get link; String? get serverUrl;/// `state` terakhir dari server.
 DeviceState? get device;/// `DateTime.now()` lokal saat [device] diterima.
 DateTime? get receivedAt; String? get pairCode; String? get model;/// Pesan untuk layar Setup (mis. server tidak terjangkau).
 String? get setupError;
/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceViewStateCopyWith<DeviceViewState> get copyWith => _$DeviceViewStateCopyWithImpl<DeviceViewState>(this as DeviceViewState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DeviceViewState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceViewState&&(identical(other.phase, _this.phase) || other.phase == _this.phase)&&(identical(other.link, _this.link) || other.link == _this.link)&&(identical(other.serverUrl, _this.serverUrl) || other.serverUrl == _this.serverUrl)&&(identical(other.device, _this.device) || other.device == _this.device)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.pairCode, _this.pairCode) || other.pairCode == _this.pairCode)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.setupError, _this.setupError) || other.setupError == _this.setupError));
}


@override
int get hashCode {
  final _this = this as DeviceViewState;
  return Object.hash(runtimeType,_this.phase,_this.link,_this.serverUrl,_this.device,_this.receivedAt,_this.pairCode,_this.model,_this.setupError);
}

@override
String toString() {
  final _this = this as DeviceViewState;
  return 'DeviceViewState(phase: ${_this.phase}, link: ${_this.link}, serverUrl: ${_this.serverUrl}, device: ${_this.device}, receivedAt: ${_this.receivedAt}, pairCode: ${_this.pairCode}, model: ${_this.model}, setupError: ${_this.setupError})';
}


}

/// @nodoc
abstract mixin class $DeviceViewStateCopyWith<$Res>  {
  factory $DeviceViewStateCopyWith(DeviceViewState value, $Res Function(DeviceViewState) _then) = _$DeviceViewStateCopyWithImpl;
@useResult
$Res call({
 AppPhase phase, LinkStatus link, String? serverUrl, DeviceState? device, DateTime? receivedAt, String? pairCode, String? model, String? setupError
});


$DeviceStateCopyWith<$Res>? get device;

}
/// @nodoc
class _$DeviceViewStateCopyWithImpl<$Res>
    implements $DeviceViewStateCopyWith<$Res> {
  _$DeviceViewStateCopyWithImpl(this._self, this._then);

  final DeviceViewState _self;
  final $Res Function(DeviceViewState) _then;

/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phase = null,Object? link = null,Object? serverUrl = freezed,Object? device = freezed,Object? receivedAt = freezed,Object? pairCode = freezed,Object? model = freezed,Object? setupError = freezed,}) {
  return _then(DeviceViewState(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as AppPhase,link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as LinkStatus,serverUrl: freezed == serverUrl ? _self.serverUrl : serverUrl // ignore: cast_nullable_to_non_nullable
as String?,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceState?,receivedAt: freezed == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,setupError: freezed == setupError ? _self.setupError : setupError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeviceStateCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $DeviceStateCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}
}


/// Adds pattern-matching-related methods to [DeviceViewState].
extension DeviceViewStatePatterns on DeviceViewState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceViewState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceViewState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceViewState value)  $default,){
final _that = this;
switch (_that) {
case _DeviceViewState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceViewState value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceViewState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AppPhase phase,  LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  String? pairCode,  String? model,  String? setupError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceViewState() when $default != null:
return $default(_that.phase,_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.pairCode,_that.model,_that.setupError);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AppPhase phase,  LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  String? pairCode,  String? model,  String? setupError)  $default,) {final _that = this;
switch (_that) {
case _DeviceViewState():
return $default(_that.phase,_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.pairCode,_that.model,_that.setupError);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AppPhase phase,  LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  String? pairCode,  String? model,  String? setupError)?  $default,) {final _that = this;
switch (_that) {
case _DeviceViewState() when $default != null:
return $default(_that.phase,_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.pairCode,_that.model,_that.setupError);case _:
  return null;

}
}

}

/// @nodoc


class _DeviceViewState extends DeviceViewState {
  const _DeviceViewState({this.phase = AppPhase.booting, this.link = LinkStatus.connecting, this.serverUrl, this.device, this.receivedAt, this.pairCode, this.model, this.setupError}): super._();
  

@override@JsonKey() final  AppPhase phase;
@override@JsonKey() final  LinkStatus link;
@override final  String? serverUrl;
/// `state` terakhir dari server.
@override final  DeviceState? device;
/// `DateTime.now()` lokal saat [device] diterima.
@override final  DateTime? receivedAt;
@override final  String? pairCode;
@override final  String? model;
/// Pesan untuk layar Setup (mis. server tidak terjangkau).
@override final  String? setupError;

/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceViewStateCopyWith<_DeviceViewState> get copyWith => __$DeviceViewStateCopyWithImpl<_DeviceViewState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceViewState&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.link, link) || other.link == link)&&(identical(other.serverUrl, serverUrl) || other.serverUrl == serverUrl)&&(identical(other.device, device) || other.device == device)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.pairCode, pairCode) || other.pairCode == pairCode)&&(identical(other.model, model) || other.model == model)&&(identical(other.setupError, setupError) || other.setupError == setupError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,phase,link,serverUrl,device,receivedAt,pairCode,model,setupError);
}

@override
String toString() {
    return 'DeviceViewState(phase: $phase, link: $link, serverUrl: $serverUrl, device: $device, receivedAt: $receivedAt, pairCode: $pairCode, model: $model, setupError: $setupError)';
}


}

/// @nodoc
abstract mixin class _$DeviceViewStateCopyWith<$Res> implements $DeviceViewStateCopyWith<$Res> {
  factory _$DeviceViewStateCopyWith(_DeviceViewState value, $Res Function(_DeviceViewState) _then) = __$DeviceViewStateCopyWithImpl;
@override @useResult
$Res call({
 AppPhase phase, LinkStatus link, String? serverUrl, DeviceState? device, DateTime? receivedAt, String? pairCode, String? model, String? setupError
});


@override $DeviceStateCopyWith<$Res>? get device;

}
/// @nodoc
class __$DeviceViewStateCopyWithImpl<$Res>
    implements _$DeviceViewStateCopyWith<$Res> {
  __$DeviceViewStateCopyWithImpl(this._self, this._then);

  final _DeviceViewState _self;
  final $Res Function(_DeviceViewState) _then;

/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phase = null,Object? link = null,Object? serverUrl = freezed,Object? device = freezed,Object? receivedAt = freezed,Object? pairCode = freezed,Object? model = freezed,Object? setupError = freezed,}) {
  return _then(_DeviceViewState(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as AppPhase,link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as LinkStatus,serverUrl: freezed == serverUrl ? _self.serverUrl : serverUrl // ignore: cast_nullable_to_non_nullable
as String?,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceState?,receivedAt: freezed == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,setupError: freezed == setupError ? _self.setupError : setupError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of DeviceViewState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeviceStateCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $DeviceStateCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}
}

// dart format on
