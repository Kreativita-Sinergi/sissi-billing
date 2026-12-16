// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tv_control.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TvControl {

 String get mode; String get host; String get token; int get psPort; int get stbPort; bool get powerToggle; int get wakeDelaySec; Map<String, List<TvStep>> get commands;
/// Create a copy of TvControl
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TvControlCopyWith<TvControl> get copyWith => _$TvControlCopyWithImpl<TvControl>(this as TvControl, _$identity);

  /// Serializes this TvControl to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TvControl;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TvControl&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.host, _this.host) || other.host == _this.host)&&(identical(other.token, _this.token) || other.token == _this.token)&&(identical(other.psPort, _this.psPort) || other.psPort == _this.psPort)&&(identical(other.stbPort, _this.stbPort) || other.stbPort == _this.stbPort)&&(identical(other.powerToggle, _this.powerToggle) || other.powerToggle == _this.powerToggle)&&(identical(other.wakeDelaySec, _this.wakeDelaySec) || other.wakeDelaySec == _this.wakeDelaySec)&&const DeepCollectionEquality().equals(other.commands, _this.commands));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TvControl;
  return Object.hash(runtimeType,_this.mode,_this.host,_this.token,_this.psPort,_this.stbPort,_this.powerToggle,_this.wakeDelaySec,const DeepCollectionEquality().hash(_this.commands));
}

@override
String toString() {
  final _this = this as TvControl;
  return 'TvControl(mode: ${_this.mode}, host: ${_this.host}, token: ${_this.token}, psPort: ${_this.psPort}, stbPort: ${_this.stbPort}, powerToggle: ${_this.powerToggle}, wakeDelaySec: ${_this.wakeDelaySec}, commands: ${_this.commands})';
}


}

/// @nodoc
abstract mixin class $TvControlCopyWith<$Res>  {
  factory $TvControlCopyWith(TvControl value, $Res Function(TvControl) _then) = _$TvControlCopyWithImpl;
@useResult
$Res call({
 String mode, String host, String token, int psPort, int stbPort, bool powerToggle, int wakeDelaySec, Map<String, List<TvStep>> commands
});




}
/// @nodoc
class _$TvControlCopyWithImpl<$Res>
    implements $TvControlCopyWith<$Res> {
  _$TvControlCopyWithImpl(this._self, this._then);

  final TvControl _self;
  final $Res Function(TvControl) _then;

/// Create a copy of TvControl
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? host = null,Object? token = null,Object? psPort = null,Object? stbPort = null,Object? powerToggle = null,Object? wakeDelaySec = null,Object? commands = null,}) {
  return _then(TvControl(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,psPort: null == psPort ? _self.psPort : psPort // ignore: cast_nullable_to_non_nullable
as int,stbPort: null == stbPort ? _self.stbPort : stbPort // ignore: cast_nullable_to_non_nullable
as int,powerToggle: null == powerToggle ? _self.powerToggle : powerToggle // ignore: cast_nullable_to_non_nullable
as bool,wakeDelaySec: null == wakeDelaySec ? _self.wakeDelaySec : wakeDelaySec // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self.commands : commands // ignore: cast_nullable_to_non_nullable
as Map<String, List<TvStep>>,
  ));
}

}


/// Adds pattern-matching-related methods to [TvControl].
extension TvControlPatterns on TvControl {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TvControl value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TvControl() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TvControl value)  $default,){
final _that = this;
switch (_that) {
case _TvControl():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TvControl value)?  $default,){
final _that = this;
switch (_that) {
case _TvControl() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String mode,  String host,  String token,  int psPort,  int stbPort,  bool powerToggle,  int wakeDelaySec,  Map<String, List<TvStep>> commands)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TvControl() when $default != null:
return $default(_that.mode,_that.host,_that.token,_that.psPort,_that.stbPort,_that.powerToggle,_that.wakeDelaySec,_that.commands);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String mode,  String host,  String token,  int psPort,  int stbPort,  bool powerToggle,  int wakeDelaySec,  Map<String, List<TvStep>> commands)  $default,) {final _that = this;
switch (_that) {
case _TvControl():
return $default(_that.mode,_that.host,_that.token,_that.psPort,_that.stbPort,_that.powerToggle,_that.wakeDelaySec,_that.commands);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String mode,  String host,  String token,  int psPort,  int stbPort,  bool powerToggle,  int wakeDelaySec,  Map<String, List<TvStep>> commands)?  $default,) {final _that = this;
switch (_that) {
case _TvControl() when $default != null:
return $default(_that.mode,_that.host,_that.token,_that.psPort,_that.stbPort,_that.powerToggle,_that.wakeDelaySec,_that.commands);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TvControl extends TvControl {
  const _TvControl({this.mode = TvMode.android, this.host = '', this.token = '', this.psPort = 0, this.stbPort = 0, this.powerToggle = false, this.wakeDelaySec = 8,  Map<String, List<TvStep>> commands = const <String, List<TvStep>>{}}): _commands = commands,super._();
  factory _TvControl.fromJson(Map<String, dynamic> json) => _$TvControlFromJson(json);

@override@JsonKey() final  String mode;
@override@JsonKey() final  String host;
@override@JsonKey() final  String token;
@override@JsonKey() final  int psPort;
@override@JsonKey() final  int stbPort;
@override@JsonKey() final  bool powerToggle;
@override@JsonKey() final  int wakeDelaySec;
 final  Map<String, List<TvStep>> _commands;
@override@JsonKey() Map<String, List<TvStep>> get commands {
  if (_commands is EqualUnmodifiableMapView) return _commands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_commands);
}


/// Create a copy of TvControl
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TvControlCopyWith<_TvControl> get copyWith => __$TvControlCopyWithImpl<_TvControl>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TvControlToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TvControl&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.host, host) || other.host == host)&&(identical(other.token, token) || other.token == token)&&(identical(other.psPort, psPort) || other.psPort == psPort)&&(identical(other.stbPort, stbPort) || other.stbPort == stbPort)&&(identical(other.powerToggle, powerToggle) || other.powerToggle == powerToggle)&&(identical(other.wakeDelaySec, wakeDelaySec) || other.wakeDelaySec == wakeDelaySec)&&const DeepCollectionEquality().equals(other.commands, _commands));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mode,host,token,psPort,stbPort,powerToggle,wakeDelaySec,const DeepCollectionEquality().hash(_commands));
}

@override
String toString() {
    return 'TvControl(mode: $mode, host: $host, token: $token, psPort: $psPort, stbPort: $stbPort, powerToggle: $powerToggle, wakeDelaySec: $wakeDelaySec, commands: $commands)';
}


}

/// @nodoc
abstract mixin class _$TvControlCopyWith<$Res> implements $TvControlCopyWith<$Res> {
  factory _$TvControlCopyWith(_TvControl value, $Res Function(_TvControl) _then) = __$TvControlCopyWithImpl;
@override @useResult
$Res call({
 String mode, String host, String token, int psPort, int stbPort, bool powerToggle, int wakeDelaySec, Map<String, List<TvStep>> commands
});




}
/// @nodoc
class __$TvControlCopyWithImpl<$Res>
    implements _$TvControlCopyWith<$Res> {
  __$TvControlCopyWithImpl(this._self, this._then);

  final _TvControl _self;
  final $Res Function(_TvControl) _then;

/// Create a copy of TvControl
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? host = null,Object? token = null,Object? psPort = null,Object? stbPort = null,Object? powerToggle = null,Object? wakeDelaySec = null,Object? commands = null,}) {
  return _then(_TvControl(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,psPort: null == psPort ? _self.psPort : psPort // ignore: cast_nullable_to_non_nullable
as int,stbPort: null == stbPort ? _self.stbPort : stbPort // ignore: cast_nullable_to_non_nullable
as int,powerToggle: null == powerToggle ? _self.powerToggle : powerToggle // ignore: cast_nullable_to_non_nullable
as bool,wakeDelaySec: null == wakeDelaySec ? _self.wakeDelaySec : wakeDelaySec // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self._commands : commands // ignore: cast_nullable_to_non_nullable
as Map<String, List<TvStep>>,
  ));
}


}


/// @nodoc
mixin _$TvStep {

 String get code; String get method; String get url; String get body; int get delayMs;
/// Create a copy of TvStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TvStepCopyWith<TvStep> get copyWith => _$TvStepCopyWithImpl<TvStep>(this as TvStep, _$identity);

  /// Serializes this TvStep to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TvStep;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TvStep&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.delayMs, _this.delayMs) || other.delayMs == _this.delayMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TvStep;
  return Object.hash(runtimeType,_this.code,_this.method,_this.url,_this.body,_this.delayMs);
}

@override
String toString() {
  final _this = this as TvStep;
  return 'TvStep(code: ${_this.code}, method: ${_this.method}, url: ${_this.url}, body: ${_this.body}, delayMs: ${_this.delayMs})';
}


}

/// @nodoc
abstract mixin class $TvStepCopyWith<$Res>  {
  factory $TvStepCopyWith(TvStep value, $Res Function(TvStep) _then) = _$TvStepCopyWithImpl;
@useResult
$Res call({
 String code, String method, String url, String body, int delayMs
});




}
/// @nodoc
class _$TvStepCopyWithImpl<$Res>
    implements $TvStepCopyWith<$Res> {
  _$TvStepCopyWithImpl(this._self, this._then);

  final TvStep _self;
  final $Res Function(TvStep) _then;

/// Create a copy of TvStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? method = null,Object? url = null,Object? body = null,Object? delayMs = null,}) {
  return _then(TvStep(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,delayMs: null == delayMs ? _self.delayMs : delayMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TvStep].
extension TvStepPatterns on TvStep {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TvStep value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TvStep() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TvStep value)  $default,){
final _that = this;
switch (_that) {
case _TvStep():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TvStep value)?  $default,){
final _that = this;
switch (_that) {
case _TvStep() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String method,  String url,  String body,  int delayMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TvStep() when $default != null:
return $default(_that.code,_that.method,_that.url,_that.body,_that.delayMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String method,  String url,  String body,  int delayMs)  $default,) {final _that = this;
switch (_that) {
case _TvStep():
return $default(_that.code,_that.method,_that.url,_that.body,_that.delayMs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String method,  String url,  String body,  int delayMs)?  $default,) {final _that = this;
switch (_that) {
case _TvStep() when $default != null:
return $default(_that.code,_that.method,_that.url,_that.body,_that.delayMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TvStep implements TvStep {
  const _TvStep({this.code = '', this.method = 'GET', this.url = '', this.body = '', this.delayMs = 0});
  factory _TvStep.fromJson(Map<String, dynamic> json) => _$TvStepFromJson(json);

@override@JsonKey() final  String code;
@override@JsonKey() final  String method;
@override@JsonKey() final  String url;
@override@JsonKey() final  String body;
@override@JsonKey() final  int delayMs;

/// Create a copy of TvStep
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TvStepCopyWith<_TvStep> get copyWith => __$TvStepCopyWithImpl<_TvStep>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TvStepToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TvStep&&(identical(other.code, code) || other.code == code)&&(identical(other.method, method) || other.method == method)&&(identical(other.url, url) || other.url == url)&&(identical(other.body, body) || other.body == body)&&(identical(other.delayMs, delayMs) || other.delayMs == delayMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,method,url,body,delayMs);
}

@override
String toString() {
    return 'TvStep(code: $code, method: $method, url: $url, body: $body, delayMs: $delayMs)';
}


}

/// @nodoc
abstract mixin class _$TvStepCopyWith<$Res> implements $TvStepCopyWith<$Res> {
  factory _$TvStepCopyWith(_TvStep value, $Res Function(_TvStep) _then) = __$TvStepCopyWithImpl;
@override @useResult
$Res call({
 String code, String method, String url, String body, int delayMs
});




}
/// @nodoc
class __$TvStepCopyWithImpl<$Res>
    implements _$TvStepCopyWith<$Res> {
  __$TvStepCopyWithImpl(this._self, this._then);

  final _TvStep _self;
  final $Res Function(_TvStep) _then;

/// Create a copy of TvStep
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? method = null,Object? url = null,Object? body = null,Object? delayMs = null,}) {
  return _then(_TvStep(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,delayMs: null == delayMs ? _self.delayMs : delayMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$TvControlResult {

 String get id; bool get ok; String get message; String get code; List<TvFoundDevice> get devices;
/// Create a copy of TvControlResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TvControlResultCopyWith<TvControlResult> get copyWith => _$TvControlResultCopyWithImpl<TvControlResult>(this as TvControlResult, _$identity);

  /// Serializes this TvControlResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TvControlResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TvControlResult&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.ok, _this.ok) || other.ok == _this.ok)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.code, _this.code) || other.code == _this.code)&&const DeepCollectionEquality().equals(other.devices, _this.devices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TvControlResult;
  return Object.hash(runtimeType,_this.id,_this.ok,_this.message,_this.code,const DeepCollectionEquality().hash(_this.devices));
}

@override
String toString() {
  final _this = this as TvControlResult;
  return 'TvControlResult(id: ${_this.id}, ok: ${_this.ok}, message: ${_this.message}, code: ${_this.code}, devices: ${_this.devices})';
}


}

/// @nodoc
abstract mixin class $TvControlResultCopyWith<$Res>  {
  factory $TvControlResultCopyWith(TvControlResult value, $Res Function(TvControlResult) _then) = _$TvControlResultCopyWithImpl;
@useResult
$Res call({
 String id, bool ok, String message, String code, List<TvFoundDevice> devices
});




}
/// @nodoc
class _$TvControlResultCopyWithImpl<$Res>
    implements $TvControlResultCopyWith<$Res> {
  _$TvControlResultCopyWithImpl(this._self, this._then);

  final TvControlResult _self;
  final $Res Function(TvControlResult) _then;

/// Create a copy of TvControlResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? ok = null,Object? message = null,Object? code = null,Object? devices = null,}) {
  return _then(TvControlResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,devices: null == devices ? _self.devices : devices // ignore: cast_nullable_to_non_nullable
as List<TvFoundDevice>,
  ));
}

}


/// Adds pattern-matching-related methods to [TvControlResult].
extension TvControlResultPatterns on TvControlResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TvControlResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TvControlResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TvControlResult value)  $default,){
final _that = this;
switch (_that) {
case _TvControlResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TvControlResult value)?  $default,){
final _that = this;
switch (_that) {
case _TvControlResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  bool ok,  String message,  String code,  List<TvFoundDevice> devices)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TvControlResult() when $default != null:
return $default(_that.id,_that.ok,_that.message,_that.code,_that.devices);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  bool ok,  String message,  String code,  List<TvFoundDevice> devices)  $default,) {final _that = this;
switch (_that) {
case _TvControlResult():
return $default(_that.id,_that.ok,_that.message,_that.code,_that.devices);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  bool ok,  String message,  String code,  List<TvFoundDevice> devices)?  $default,) {final _that = this;
switch (_that) {
case _TvControlResult() when $default != null:
return $default(_that.id,_that.ok,_that.message,_that.code,_that.devices);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TvControlResult implements TvControlResult {
  const _TvControlResult({this.id = '', required this.ok, this.message = '', this.code = '',  List<TvFoundDevice> devices = const <TvFoundDevice>[]}): _devices = devices;
  factory _TvControlResult.fromJson(Map<String, dynamic> json) => _$TvControlResultFromJson(json);

@override@JsonKey() final  String id;
@override final  bool ok;
@override@JsonKey() final  String message;
@override@JsonKey() final  String code;
 final  List<TvFoundDevice> _devices;
@override@JsonKey() List<TvFoundDevice> get devices {
  if (_devices is EqualUnmodifiableListView) return _devices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_devices);
}


/// Create a copy of TvControlResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TvControlResultCopyWith<_TvControlResult> get copyWith => __$TvControlResultCopyWithImpl<_TvControlResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TvControlResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TvControlResult&&(identical(other.id, id) || other.id == id)&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.message, message) || other.message == message)&&(identical(other.code, code) || other.code == code)&&const DeepCollectionEquality().equals(other.devices, _devices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,ok,message,code,const DeepCollectionEquality().hash(_devices));
}

@override
String toString() {
    return 'TvControlResult(id: $id, ok: $ok, message: $message, code: $code, devices: $devices)';
}


}

/// @nodoc
abstract mixin class _$TvControlResultCopyWith<$Res> implements $TvControlResultCopyWith<$Res> {
  factory _$TvControlResultCopyWith(_TvControlResult value, $Res Function(_TvControlResult) _then) = __$TvControlResultCopyWithImpl;
@override @useResult
$Res call({
 String id, bool ok, String message, String code, List<TvFoundDevice> devices
});




}
/// @nodoc
class __$TvControlResultCopyWithImpl<$Res>
    implements _$TvControlResultCopyWith<$Res> {
  __$TvControlResultCopyWithImpl(this._self, this._then);

  final _TvControlResult _self;
  final $Res Function(_TvControlResult) _then;

/// Create a copy of TvControlResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? ok = null,Object? message = null,Object? code = null,Object? devices = null,}) {
  return _then(_TvControlResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,devices: null == devices ? _self._devices : devices // ignore: cast_nullable_to_non_nullable
as List<TvFoundDevice>,
  ));
}


}


/// @nodoc
mixin _$TvFoundDevice {

 String get host; String get name;
/// Create a copy of TvFoundDevice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TvFoundDeviceCopyWith<TvFoundDevice> get copyWith => _$TvFoundDeviceCopyWithImpl<TvFoundDevice>(this as TvFoundDevice, _$identity);

  /// Serializes this TvFoundDevice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TvFoundDevice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TvFoundDevice&&(identical(other.host, _this.host) || other.host == _this.host)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TvFoundDevice;
  return Object.hash(runtimeType,_this.host,_this.name);
}

@override
String toString() {
  final _this = this as TvFoundDevice;
  return 'TvFoundDevice(host: ${_this.host}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $TvFoundDeviceCopyWith<$Res>  {
  factory $TvFoundDeviceCopyWith(TvFoundDevice value, $Res Function(TvFoundDevice) _then) = _$TvFoundDeviceCopyWithImpl;
@useResult
$Res call({
 String host, String name
});




}
/// @nodoc
class _$TvFoundDeviceCopyWithImpl<$Res>
    implements $TvFoundDeviceCopyWith<$Res> {
  _$TvFoundDeviceCopyWithImpl(this._self, this._then);

  final TvFoundDevice _self;
  final $Res Function(TvFoundDevice) _then;

/// Create a copy of TvFoundDevice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? host = null,Object? name = null,}) {
  return _then(TvFoundDevice(
host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [TvFoundDevice].
extension TvFoundDevicePatterns on TvFoundDevice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TvFoundDevice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TvFoundDevice() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TvFoundDevice value)  $default,){
final _that = this;
switch (_that) {
case _TvFoundDevice():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TvFoundDevice value)?  $default,){
final _that = this;
switch (_that) {
case _TvFoundDevice() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String host,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TvFoundDevice() when $default != null:
return $default(_that.host,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String host,  String name)  $default,) {final _that = this;
switch (_that) {
case _TvFoundDevice():
return $default(_that.host,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String host,  String name)?  $default,) {final _that = this;
switch (_that) {
case _TvFoundDevice() when $default != null:
return $default(_that.host,_that.name);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TvFoundDevice implements TvFoundDevice {
  const _TvFoundDevice({this.host = '', this.name = ''});
  factory _TvFoundDevice.fromJson(Map<String, dynamic> json) => _$TvFoundDeviceFromJson(json);

@override@JsonKey() final  String host;
@override@JsonKey() final  String name;

/// Create a copy of TvFoundDevice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TvFoundDeviceCopyWith<_TvFoundDevice> get copyWith => __$TvFoundDeviceCopyWithImpl<_TvFoundDevice>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TvFoundDeviceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TvFoundDevice&&(identical(other.host, host) || other.host == host)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,host,name);
}

@override
String toString() {
    return 'TvFoundDevice(host: $host, name: $name)';
}


}

/// @nodoc
abstract mixin class _$TvFoundDeviceCopyWith<$Res> implements $TvFoundDeviceCopyWith<$Res> {
  factory _$TvFoundDeviceCopyWith(_TvFoundDevice value, $Res Function(_TvFoundDevice) _then) = __$TvFoundDeviceCopyWithImpl;
@override @useResult
$Res call({
 String host, String name
});




}
/// @nodoc
class __$TvFoundDeviceCopyWithImpl<$Res>
    implements _$TvFoundDeviceCopyWith<$Res> {
  __$TvFoundDeviceCopyWithImpl(this._self, this._then);

  final _TvFoundDevice _self;
  final $Res Function(_TvFoundDevice) _then;

/// Create a copy of TvFoundDevice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? host = null,Object? name = null,}) {
  return _then(_TvFoundDevice(
host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
