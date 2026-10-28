// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_api_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RegisterRequest {

 String get model; String get appVersion;
/// Create a copy of RegisterRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterRequestCopyWith<RegisterRequest> get copyWith => _$RegisterRequestCopyWithImpl<RegisterRequest>(this as RegisterRequest, _$identity);

  /// Serializes this RegisterRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RegisterRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterRequest&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RegisterRequest;
  return Object.hash(runtimeType,_this.model,_this.appVersion);
}

@override
String toString() {
  final _this = this as RegisterRequest;
  return 'RegisterRequest(model: ${_this.model}, appVersion: ${_this.appVersion})';
}


}

/// @nodoc
abstract mixin class $RegisterRequestCopyWith<$Res>  {
  factory $RegisterRequestCopyWith(RegisterRequest value, $Res Function(RegisterRequest) _then) = _$RegisterRequestCopyWithImpl;
@useResult
$Res call({
 String model, String appVersion
});




}
/// @nodoc
class _$RegisterRequestCopyWithImpl<$Res>
    implements $RegisterRequestCopyWith<$Res> {
  _$RegisterRequestCopyWithImpl(this._self, this._then);

  final RegisterRequest _self;
  final $Res Function(RegisterRequest) _then;

/// Create a copy of RegisterRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = null,Object? appVersion = null,}) {
  return _then(RegisterRequest(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RegisterRequest].
extension RegisterRequestPatterns on RegisterRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegisterRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegisterRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegisterRequest value)  $default,){
final _that = this;
switch (_that) {
case _RegisterRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegisterRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RegisterRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String model,  String appVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegisterRequest() when $default != null:
return $default(_that.model,_that.appVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String model,  String appVersion)  $default,) {final _that = this;
switch (_that) {
case _RegisterRequest():
return $default(_that.model,_that.appVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String model,  String appVersion)?  $default,) {final _that = this;
switch (_that) {
case _RegisterRequest() when $default != null:
return $default(_that.model,_that.appVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegisterRequest implements RegisterRequest {
  const _RegisterRequest({required this.model, required this.appVersion});
  factory _RegisterRequest.fromJson(Map<String, dynamic> json) => _$RegisterRequestFromJson(json);

@override final  String model;
@override final  String appVersion;

/// Create a copy of RegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegisterRequestCopyWith<_RegisterRequest> get copyWith => __$RegisterRequestCopyWithImpl<_RegisterRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegisterRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegisterRequest&&(identical(other.model, model) || other.model == model)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,model,appVersion);
}

@override
String toString() {
    return 'RegisterRequest(model: $model, appVersion: $appVersion)';
}


}

/// @nodoc
abstract mixin class _$RegisterRequestCopyWith<$Res> implements $RegisterRequestCopyWith<$Res> {
  factory _$RegisterRequestCopyWith(_RegisterRequest value, $Res Function(_RegisterRequest) _then) = __$RegisterRequestCopyWithImpl;
@override @useResult
$Res call({
 String model, String appVersion
});




}
/// @nodoc
class __$RegisterRequestCopyWithImpl<$Res>
    implements _$RegisterRequestCopyWith<$Res> {
  __$RegisterRequestCopyWithImpl(this._self, this._then);

  final _RegisterRequest _self;
  final $Res Function(_RegisterRequest) _then;

/// Create a copy of RegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? model = null,Object? appVersion = null,}) {
  return _then(_RegisterRequest(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RegisterResult {

 String get deviceId; String get token; String get pairCode;
/// Create a copy of RegisterResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterResultCopyWith<RegisterResult> get copyWith => _$RegisterResultCopyWithImpl<RegisterResult>(this as RegisterResult, _$identity);

  /// Serializes this RegisterResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RegisterResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterResult&&(identical(other.deviceId, _this.deviceId) || other.deviceId == _this.deviceId)&&(identical(other.token, _this.token) || other.token == _this.token)&&(identical(other.pairCode, _this.pairCode) || other.pairCode == _this.pairCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RegisterResult;
  return Object.hash(runtimeType,_this.deviceId,_this.token,_this.pairCode);
}

@override
String toString() {
  final _this = this as RegisterResult;
  return 'RegisterResult(deviceId: ${_this.deviceId}, token: ${_this.token}, pairCode: ${_this.pairCode})';
}


}

/// @nodoc
abstract mixin class $RegisterResultCopyWith<$Res>  {
  factory $RegisterResultCopyWith(RegisterResult value, $Res Function(RegisterResult) _then) = _$RegisterResultCopyWithImpl;
@useResult
$Res call({
 String deviceId, String token, String pairCode
});




}
/// @nodoc
class _$RegisterResultCopyWithImpl<$Res>
    implements $RegisterResultCopyWith<$Res> {
  _$RegisterResultCopyWithImpl(this._self, this._then);

  final RegisterResult _self;
  final $Res Function(RegisterResult) _then;

/// Create a copy of RegisterResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deviceId = null,Object? token = null,Object? pairCode = null,}) {
  return _then(RegisterResult(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,pairCode: null == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RegisterResult].
extension RegisterResultPatterns on RegisterResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegisterResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegisterResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegisterResult value)  $default,){
final _that = this;
switch (_that) {
case _RegisterResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegisterResult value)?  $default,){
final _that = this;
switch (_that) {
case _RegisterResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String deviceId,  String token,  String pairCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegisterResult() when $default != null:
return $default(_that.deviceId,_that.token,_that.pairCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String deviceId,  String token,  String pairCode)  $default,) {final _that = this;
switch (_that) {
case _RegisterResult():
return $default(_that.deviceId,_that.token,_that.pairCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String deviceId,  String token,  String pairCode)?  $default,) {final _that = this;
switch (_that) {
case _RegisterResult() when $default != null:
return $default(_that.deviceId,_that.token,_that.pairCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegisterResult implements RegisterResult {
  const _RegisterResult({required this.deviceId, required this.token, required this.pairCode});
  factory _RegisterResult.fromJson(Map<String, dynamic> json) => _$RegisterResultFromJson(json);

@override final  String deviceId;
@override final  String token;
@override final  String pairCode;

/// Create a copy of RegisterResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegisterResultCopyWith<_RegisterResult> get copyWith => __$RegisterResultCopyWithImpl<_RegisterResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegisterResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegisterResult&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.token, token) || other.token == token)&&(identical(other.pairCode, pairCode) || other.pairCode == pairCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deviceId,token,pairCode);
}

@override
String toString() {
    return 'RegisterResult(deviceId: $deviceId, token: $token, pairCode: $pairCode)';
}


}

/// @nodoc
abstract mixin class _$RegisterResultCopyWith<$Res> implements $RegisterResultCopyWith<$Res> {
  factory _$RegisterResultCopyWith(_RegisterResult value, $Res Function(_RegisterResult) _then) = __$RegisterResultCopyWithImpl;
@override @useResult
$Res call({
 String deviceId, String token, String pairCode
});




}
/// @nodoc
class __$RegisterResultCopyWithImpl<$Res>
    implements _$RegisterResultCopyWith<$Res> {
  __$RegisterResultCopyWithImpl(this._self, this._then);

  final _RegisterResult _self;
  final $Res Function(_RegisterResult) _then;

/// Create a copy of RegisterResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deviceId = null,Object? token = null,Object? pairCode = null,}) {
  return _then(_RegisterResult(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,pairCode: null == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CallRequest {

 CallKind get kind; String get message;/// Item pesanan (kind = order) — kasir menyetujuinya dengan satu klik.
 List<CallItem> get items;/// Paket yang diminta (kind = extend).
 String? get packageId;
/// Create a copy of CallRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CallRequestCopyWith<CallRequest> get copyWith => _$CallRequestCopyWithImpl<CallRequest>(this as CallRequest, _$identity);

  /// Serializes this CallRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CallRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CallRequest&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.message, _this.message) || other.message == _this.message)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.packageId, _this.packageId) || other.packageId == _this.packageId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CallRequest;
  return Object.hash(runtimeType,_this.kind,_this.message,const DeepCollectionEquality().hash(_this.items),_this.packageId);
}

@override
String toString() {
  final _this = this as CallRequest;
  return 'CallRequest(kind: ${_this.kind}, message: ${_this.message}, items: ${_this.items}, packageId: ${_this.packageId})';
}


}

/// @nodoc
abstract mixin class $CallRequestCopyWith<$Res>  {
  factory $CallRequestCopyWith(CallRequest value, $Res Function(CallRequest) _then) = _$CallRequestCopyWithImpl;
@useResult
$Res call({
 CallKind kind, String message, List<CallItem> items, String? packageId
});




}
/// @nodoc
class _$CallRequestCopyWithImpl<$Res>
    implements $CallRequestCopyWith<$Res> {
  _$CallRequestCopyWithImpl(this._self, this._then);

  final CallRequest _self;
  final $Res Function(CallRequest) _then;

/// Create a copy of CallRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? message = null,Object? items = null,Object? packageId = freezed,}) {
  return _then(CallRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CallKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<CallItem>,packageId: freezed == packageId ? _self.packageId : packageId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CallRequest].
extension CallRequestPatterns on CallRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CallRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CallRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CallRequest value)  $default,){
final _that = this;
switch (_that) {
case _CallRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CallRequest value)?  $default,){
final _that = this;
switch (_that) {
case _CallRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CallKind kind,  String message,  List<CallItem> items,  String? packageId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CallRequest() when $default != null:
return $default(_that.kind,_that.message,_that.items,_that.packageId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CallKind kind,  String message,  List<CallItem> items,  String? packageId)  $default,) {final _that = this;
switch (_that) {
case _CallRequest():
return $default(_that.kind,_that.message,_that.items,_that.packageId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CallKind kind,  String message,  List<CallItem> items,  String? packageId)?  $default,) {final _that = this;
switch (_that) {
case _CallRequest() when $default != null:
return $default(_that.kind,_that.message,_that.items,_that.packageId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CallRequest implements CallRequest {
  const _CallRequest({required this.kind, this.message = '',  List<CallItem> items = const <CallItem>[], this.packageId}): _items = items;
  factory _CallRequest.fromJson(Map<String, dynamic> json) => _$CallRequestFromJson(json);

@override final  CallKind kind;
@override@JsonKey() final  String message;
/// Item pesanan (kind = order) — kasir menyetujuinya dengan satu klik.
 final  List<CallItem> _items;
/// Item pesanan (kind = order) — kasir menyetujuinya dengan satu klik.
@override@JsonKey() List<CallItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Paket yang diminta (kind = extend).
@override final  String? packageId;

/// Create a copy of CallRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CallRequestCopyWith<_CallRequest> get copyWith => __$CallRequestCopyWithImpl<_CallRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CallRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CallRequest&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.packageId, packageId) || other.packageId == packageId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,message,const DeepCollectionEquality().hash(_items),packageId);
}

@override
String toString() {
    return 'CallRequest(kind: $kind, message: $message, items: $items, packageId: $packageId)';
}


}

/// @nodoc
abstract mixin class _$CallRequestCopyWith<$Res> implements $CallRequestCopyWith<$Res> {
  factory _$CallRequestCopyWith(_CallRequest value, $Res Function(_CallRequest) _then) = __$CallRequestCopyWithImpl;
@override @useResult
$Res call({
 CallKind kind, String message, List<CallItem> items, String? packageId
});




}
/// @nodoc
class __$CallRequestCopyWithImpl<$Res>
    implements _$CallRequestCopyWith<$Res> {
  __$CallRequestCopyWithImpl(this._self, this._then);

  final _CallRequest _self;
  final $Res Function(_CallRequest) _then;

/// Create a copy of CallRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? message = null,Object? items = null,Object? packageId = freezed,}) {
  return _then(_CallRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CallKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<CallItem>,packageId: freezed == packageId ? _self.packageId : packageId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CallItem {

 String get productId; int get qty;
/// Create a copy of CallItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CallItemCopyWith<CallItem> get copyWith => _$CallItemCopyWithImpl<CallItem>(this as CallItem, _$identity);

  /// Serializes this CallItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CallItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CallItem&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.qty, _this.qty) || other.qty == _this.qty));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CallItem;
  return Object.hash(runtimeType,_this.productId,_this.qty);
}

@override
String toString() {
  final _this = this as CallItem;
  return 'CallItem(productId: ${_this.productId}, qty: ${_this.qty})';
}


}

/// @nodoc
abstract mixin class $CallItemCopyWith<$Res>  {
  factory $CallItemCopyWith(CallItem value, $Res Function(CallItem) _then) = _$CallItemCopyWithImpl;
@useResult
$Res call({
 String productId, int qty
});




}
/// @nodoc
class _$CallItemCopyWithImpl<$Res>
    implements $CallItemCopyWith<$Res> {
  _$CallItemCopyWithImpl(this._self, this._then);

  final CallItem _self;
  final $Res Function(CallItem) _then;

/// Create a copy of CallItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productId = null,Object? qty = null,}) {
  return _then(CallItem(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CallItem].
extension CallItemPatterns on CallItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CallItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CallItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CallItem value)  $default,){
final _that = this;
switch (_that) {
case _CallItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CallItem value)?  $default,){
final _that = this;
switch (_that) {
case _CallItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String productId,  int qty)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CallItem() when $default != null:
return $default(_that.productId,_that.qty);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String productId,  int qty)  $default,) {final _that = this;
switch (_that) {
case _CallItem():
return $default(_that.productId,_that.qty);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String productId,  int qty)?  $default,) {final _that = this;
switch (_that) {
case _CallItem() when $default != null:
return $default(_that.productId,_that.qty);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CallItem implements CallItem {
  const _CallItem({required this.productId, required this.qty});
  factory _CallItem.fromJson(Map<String, dynamic> json) => _$CallItemFromJson(json);

@override final  String productId;
@override final  int qty;

/// Create a copy of CallItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CallItemCopyWith<_CallItem> get copyWith => __$CallItemCopyWithImpl<_CallItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CallItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CallItem&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.qty, qty) || other.qty == qty));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,productId,qty);
}

@override
String toString() {
    return 'CallItem(productId: $productId, qty: $qty)';
}


}

/// @nodoc
abstract mixin class _$CallItemCopyWith<$Res> implements $CallItemCopyWith<$Res> {
  factory _$CallItemCopyWith(_CallItem value, $Res Function(_CallItem) _then) = __$CallItemCopyWithImpl;
@override @useResult
$Res call({
 String productId, int qty
});




}
/// @nodoc
class __$CallItemCopyWithImpl<$Res>
    implements _$CallItemCopyWith<$Res> {
  __$CallItemCopyWithImpl(this._self, this._then);

  final _CallItem _self;
  final $Res Function(_CallItem) _then;

/// Create a copy of CallItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? productId = null,Object? qty = null,}) {
  return _then(_CallItem(
productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$DeviceCall {

 String get id; String get kind; String get message; String get status;
/// Create a copy of DeviceCall
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceCallCopyWith<DeviceCall> get copyWith => _$DeviceCallCopyWithImpl<DeviceCall>(this as DeviceCall, _$identity);

  /// Serializes this DeviceCall to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceCall;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceCall&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceCall;
  return Object.hash(runtimeType,_this.id,_this.kind,_this.message,_this.status);
}

@override
String toString() {
  final _this = this as DeviceCall;
  return 'DeviceCall(id: ${_this.id}, kind: ${_this.kind}, message: ${_this.message}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $DeviceCallCopyWith<$Res>  {
  factory $DeviceCallCopyWith(DeviceCall value, $Res Function(DeviceCall) _then) = _$DeviceCallCopyWithImpl;
@useResult
$Res call({
 String id, String kind, String message, String status
});




}
/// @nodoc
class _$DeviceCallCopyWithImpl<$Res>
    implements $DeviceCallCopyWith<$Res> {
  _$DeviceCallCopyWithImpl(this._self, this._then);

  final DeviceCall _self;
  final $Res Function(DeviceCall) _then;

/// Create a copy of DeviceCall
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? message = null,Object? status = null,}) {
  return _then(DeviceCall(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DeviceCall].
extension DeviceCallPatterns on DeviceCall {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceCall value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceCall() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceCall value)  $default,){
final _that = this;
switch (_that) {
case _DeviceCall():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceCall value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceCall() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String kind,  String message,  String status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceCall() when $default != null:
return $default(_that.id,_that.kind,_that.message,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String kind,  String message,  String status)  $default,) {final _that = this;
switch (_that) {
case _DeviceCall():
return $default(_that.id,_that.kind,_that.message,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String kind,  String message,  String status)?  $default,) {final _that = this;
switch (_that) {
case _DeviceCall() when $default != null:
return $default(_that.id,_that.kind,_that.message,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeviceCall implements DeviceCall {
  const _DeviceCall({this.id = '', this.kind = '', this.message = '', this.status = ''});
  factory _DeviceCall.fromJson(Map<String, dynamic> json) => _$DeviceCallFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String kind;
@override@JsonKey() final  String message;
@override@JsonKey() final  String status;

/// Create a copy of DeviceCall
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceCallCopyWith<_DeviceCall> get copyWith => __$DeviceCallCopyWithImpl<_DeviceCall>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceCallToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceCall&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.message, message) || other.message == message)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,kind,message,status);
}

@override
String toString() {
    return 'DeviceCall(id: $id, kind: $kind, message: $message, status: $status)';
}


}

/// @nodoc
abstract mixin class _$DeviceCallCopyWith<$Res> implements $DeviceCallCopyWith<$Res> {
  factory _$DeviceCallCopyWith(_DeviceCall value, $Res Function(_DeviceCall) _then) = __$DeviceCallCopyWithImpl;
@override @useResult
$Res call({
 String id, String kind, String message, String status
});




}
/// @nodoc
class __$DeviceCallCopyWithImpl<$Res>
    implements _$DeviceCallCopyWith<$Res> {
  __$DeviceCallCopyWithImpl(this._self, this._then);

  final _DeviceCall _self;
  final $Res Function(_DeviceCall) _then;

/// Create a copy of DeviceCall
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? message = null,Object? status = null,}) {
  return _then(_DeviceCall(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$HdmiInput {

 String get id; String get label;
/// Create a copy of HdmiInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HdmiInputCopyWith<HdmiInput> get copyWith => _$HdmiInputCopyWithImpl<HdmiInput>(this as HdmiInput, _$identity);

  /// Serializes this HdmiInput to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HdmiInput;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HdmiInput&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.label, _this.label) || other.label == _this.label));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HdmiInput;
  return Object.hash(runtimeType,_this.id,_this.label);
}

@override
String toString() {
  final _this = this as HdmiInput;
  return 'HdmiInput(id: ${_this.id}, label: ${_this.label})';
}


}

/// @nodoc
abstract mixin class $HdmiInputCopyWith<$Res>  {
  factory $HdmiInputCopyWith(HdmiInput value, $Res Function(HdmiInput) _then) = _$HdmiInputCopyWithImpl;
@useResult
$Res call({
 String id, String label
});




}
/// @nodoc
class _$HdmiInputCopyWithImpl<$Res>
    implements $HdmiInputCopyWith<$Res> {
  _$HdmiInputCopyWithImpl(this._self, this._then);

  final HdmiInput _self;
  final $Res Function(HdmiInput) _then;

/// Create a copy of HdmiInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? label = null,}) {
  return _then(HdmiInput(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [HdmiInput].
extension HdmiInputPatterns on HdmiInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HdmiInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HdmiInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HdmiInput value)  $default,){
final _that = this;
switch (_that) {
case _HdmiInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HdmiInput value)?  $default,){
final _that = this;
switch (_that) {
case _HdmiInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String label)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HdmiInput() when $default != null:
return $default(_that.id,_that.label);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String label)  $default,) {final _that = this;
switch (_that) {
case _HdmiInput():
return $default(_that.id,_that.label);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String label)?  $default,) {final _that = this;
switch (_that) {
case _HdmiInput() when $default != null:
return $default(_that.id,_that.label);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HdmiInput implements HdmiInput {
  const _HdmiInput({required this.id, this.label = ''});
  factory _HdmiInput.fromJson(Map<String, dynamic> json) => _$HdmiInputFromJson(json);

@override final  String id;
@override@JsonKey() final  String label;

/// Create a copy of HdmiInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HdmiInputCopyWith<_HdmiInput> get copyWith => __$HdmiInputCopyWithImpl<_HdmiInput>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HdmiInputToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HdmiInput&&(identical(other.id, id) || other.id == id)&&(identical(other.label, label) || other.label == label));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,label);
}

@override
String toString() {
    return 'HdmiInput(id: $id, label: $label)';
}


}

/// @nodoc
abstract mixin class _$HdmiInputCopyWith<$Res> implements $HdmiInputCopyWith<$Res> {
  factory _$HdmiInputCopyWith(_HdmiInput value, $Res Function(_HdmiInput) _then) = __$HdmiInputCopyWithImpl;
@override @useResult
$Res call({
 String id, String label
});




}
/// @nodoc
class __$HdmiInputCopyWithImpl<$Res>
    implements _$HdmiInputCopyWith<$Res> {
  __$HdmiInputCopyWithImpl(this._self, this._then);

  final _HdmiInput _self;
  final $Res Function(_HdmiInput) _then;

/// Create a copy of HdmiInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? label = null,}) {
  return _then(_HdmiInput(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$InputsRequest {

 List<HdmiInput> get inputs;
/// Create a copy of InputsRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InputsRequestCopyWith<InputsRequest> get copyWith => _$InputsRequestCopyWithImpl<InputsRequest>(this as InputsRequest, _$identity);

  /// Serializes this InputsRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as InputsRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InputsRequest&&const DeepCollectionEquality().equals(other.inputs, _this.inputs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as InputsRequest;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.inputs));
}

@override
String toString() {
  final _this = this as InputsRequest;
  return 'InputsRequest(inputs: ${_this.inputs})';
}


}

/// @nodoc
abstract mixin class $InputsRequestCopyWith<$Res>  {
  factory $InputsRequestCopyWith(InputsRequest value, $Res Function(InputsRequest) _then) = _$InputsRequestCopyWithImpl;
@useResult
$Res call({
 List<HdmiInput> inputs
});




}
/// @nodoc
class _$InputsRequestCopyWithImpl<$Res>
    implements $InputsRequestCopyWith<$Res> {
  _$InputsRequestCopyWithImpl(this._self, this._then);

  final InputsRequest _self;
  final $Res Function(InputsRequest) _then;

/// Create a copy of InputsRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inputs = null,}) {
  return _then(InputsRequest(
inputs: null == inputs ? _self.inputs : inputs // ignore: cast_nullable_to_non_nullable
as List<HdmiInput>,
  ));
}

}


/// Adds pattern-matching-related methods to [InputsRequest].
extension InputsRequestPatterns on InputsRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InputsRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InputsRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InputsRequest value)  $default,){
final _that = this;
switch (_that) {
case _InputsRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InputsRequest value)?  $default,){
final _that = this;
switch (_that) {
case _InputsRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<HdmiInput> inputs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InputsRequest() when $default != null:
return $default(_that.inputs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<HdmiInput> inputs)  $default,) {final _that = this;
switch (_that) {
case _InputsRequest():
return $default(_that.inputs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<HdmiInput> inputs)?  $default,) {final _that = this;
switch (_that) {
case _InputsRequest() when $default != null:
return $default(_that.inputs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InputsRequest implements InputsRequest {
  const _InputsRequest({required  List<HdmiInput> inputs}): _inputs = inputs;
  factory _InputsRequest.fromJson(Map<String, dynamic> json) => _$InputsRequestFromJson(json);

 final  List<HdmiInput> _inputs;
@override List<HdmiInput> get inputs {
  if (_inputs is EqualUnmodifiableListView) return _inputs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_inputs);
}


/// Create a copy of InputsRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InputsRequestCopyWith<_InputsRequest> get copyWith => __$InputsRequestCopyWithImpl<_InputsRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InputsRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InputsRequest&&const DeepCollectionEquality().equals(other.inputs, _inputs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_inputs));
}

@override
String toString() {
    return 'InputsRequest(inputs: $inputs)';
}


}

/// @nodoc
abstract mixin class _$InputsRequestCopyWith<$Res> implements $InputsRequestCopyWith<$Res> {
  factory _$InputsRequestCopyWith(_InputsRequest value, $Res Function(_InputsRequest) _then) = __$InputsRequestCopyWithImpl;
@override @useResult
$Res call({
 List<HdmiInput> inputs
});




}
/// @nodoc
class __$InputsRequestCopyWithImpl<$Res>
    implements _$InputsRequestCopyWith<$Res> {
  __$InputsRequestCopyWithImpl(this._self, this._then);

  final _InputsRequest _self;
  final $Res Function(_InputsRequest) _then;

/// Create a copy of InputsRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inputs = null,}) {
  return _then(_InputsRequest(
inputs: null == inputs ? _self._inputs : inputs // ignore: cast_nullable_to_non_nullable
as List<HdmiInput>,
  ));
}


}

// dart format on
