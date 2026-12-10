// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pc_view_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PcNotice {

 String get title; String get body; bool get urgent; DateTime get until;
/// Create a copy of PcNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PcNoticeCopyWith<PcNotice> get copyWith => _$PcNoticeCopyWithImpl<PcNotice>(this as PcNotice, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PcNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PcNotice&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.urgent, _this.urgent) || other.urgent == _this.urgent)&&(identical(other.until, _this.until) || other.until == _this.until));
}


@override
int get hashCode {
  final _this = this as PcNotice;
  return Object.hash(runtimeType,_this.title,_this.body,_this.urgent,_this.until);
}

@override
String toString() {
  final _this = this as PcNotice;
  return 'PcNotice(title: ${_this.title}, body: ${_this.body}, urgent: ${_this.urgent}, until: ${_this.until})';
}


}

/// @nodoc
abstract mixin class $PcNoticeCopyWith<$Res>  {
  factory $PcNoticeCopyWith(PcNotice value, $Res Function(PcNotice) _then) = _$PcNoticeCopyWithImpl;
@useResult
$Res call({
 String title, String body, bool urgent, DateTime until
});




}
/// @nodoc
class _$PcNoticeCopyWithImpl<$Res>
    implements $PcNoticeCopyWith<$Res> {
  _$PcNoticeCopyWithImpl(this._self, this._then);

  final PcNotice _self;
  final $Res Function(PcNotice) _then;

/// Create a copy of PcNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? body = null,Object? urgent = null,Object? until = null,}) {
  return _then(PcNotice(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,urgent: null == urgent ? _self.urgent : urgent // ignore: cast_nullable_to_non_nullable
as bool,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PcNotice].
extension PcNoticePatterns on PcNotice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PcNotice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PcNotice() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PcNotice value)  $default,){
final _that = this;
switch (_that) {
case _PcNotice():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PcNotice value)?  $default,){
final _that = this;
switch (_that) {
case _PcNotice() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String title,  String body,  bool urgent,  DateTime until)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PcNotice() when $default != null:
return $default(_that.title,_that.body,_that.urgent,_that.until);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String title,  String body,  bool urgent,  DateTime until)  $default,) {final _that = this;
switch (_that) {
case _PcNotice():
return $default(_that.title,_that.body,_that.urgent,_that.until);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String title,  String body,  bool urgent,  DateTime until)?  $default,) {final _that = this;
switch (_that) {
case _PcNotice() when $default != null:
return $default(_that.title,_that.body,_that.urgent,_that.until);case _:
  return null;

}
}

}

/// @nodoc


class _PcNotice implements PcNotice {
  const _PcNotice({required this.title, this.body = '', this.urgent = false, required this.until});
  

@override final  String title;
@override@JsonKey() final  String body;
@override@JsonKey() final  bool urgent;
@override final  DateTime until;

/// Create a copy of PcNotice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PcNoticeCopyWith<_PcNotice> get copyWith => __$PcNoticeCopyWithImpl<_PcNotice>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PcNotice&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&(identical(other.urgent, urgent) || other.urgent == urgent)&&(identical(other.until, until) || other.until == until));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title,body,urgent,until);
}

@override
String toString() {
    return 'PcNotice(title: $title, body: $body, urgent: $urgent, until: $until)';
}


}

/// @nodoc
abstract mixin class _$PcNoticeCopyWith<$Res> implements $PcNoticeCopyWith<$Res> {
  factory _$PcNoticeCopyWith(_PcNotice value, $Res Function(_PcNotice) _then) = __$PcNoticeCopyWithImpl;
@override @useResult
$Res call({
 String title, String body, bool urgent, DateTime until
});




}
/// @nodoc
class __$PcNoticeCopyWithImpl<$Res>
    implements _$PcNoticeCopyWith<$Res> {
  __$PcNoticeCopyWithImpl(this._self, this._then);

  final _PcNotice _self;
  final $Res Function(_PcNotice) _then;

/// Create a copy of PcNotice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? body = null,Object? urgent = null,Object? until = null,}) {
  return _then(_PcNotice(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,urgent: null == urgent ? _self.urgent : urgent // ignore: cast_nullable_to_non_nullable
as bool,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$PcViewState {

 LinkStatus get link; String? get serverUrl;/// `state` terakhir dari server (atau dari potret tersimpan saat boot offline).
 DeviceState? get device;/// `DateTime.now()` lokal saat [device] diterima.
 DateTime? get receivedAt;/// Kontak terakhir yang berhasil dengan server (WS/REST).
 DateTime? get lastContactAt; String? get pairCode;/// Kasir menekan "Kunci" — berlaku sampai sesi berikutnya / "Buka".
 bool get manualLock;/// Kasir menekan "Buka untuk perawatan" (stasiun tanpa sesi).
 bool get maintenanceUnlock; PcNotice? get notice; String? get error;
/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PcViewStateCopyWith<PcViewState> get copyWith => _$PcViewStateCopyWithImpl<PcViewState>(this as PcViewState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PcViewState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PcViewState&&(identical(other.link, _this.link) || other.link == _this.link)&&(identical(other.serverUrl, _this.serverUrl) || other.serverUrl == _this.serverUrl)&&(identical(other.device, _this.device) || other.device == _this.device)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.lastContactAt, _this.lastContactAt) || other.lastContactAt == _this.lastContactAt)&&(identical(other.pairCode, _this.pairCode) || other.pairCode == _this.pairCode)&&(identical(other.manualLock, _this.manualLock) || other.manualLock == _this.manualLock)&&(identical(other.maintenanceUnlock, _this.maintenanceUnlock) || other.maintenanceUnlock == _this.maintenanceUnlock)&&(identical(other.notice, _this.notice) || other.notice == _this.notice)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as PcViewState;
  return Object.hash(runtimeType,_this.link,_this.serverUrl,_this.device,_this.receivedAt,_this.lastContactAt,_this.pairCode,_this.manualLock,_this.maintenanceUnlock,_this.notice,_this.error);
}

@override
String toString() {
  final _this = this as PcViewState;
  return 'PcViewState(link: ${_this.link}, serverUrl: ${_this.serverUrl}, device: ${_this.device}, receivedAt: ${_this.receivedAt}, lastContactAt: ${_this.lastContactAt}, pairCode: ${_this.pairCode}, manualLock: ${_this.manualLock}, maintenanceUnlock: ${_this.maintenanceUnlock}, notice: ${_this.notice}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $PcViewStateCopyWith<$Res>  {
  factory $PcViewStateCopyWith(PcViewState value, $Res Function(PcViewState) _then) = _$PcViewStateCopyWithImpl;
@useResult
$Res call({
 LinkStatus link, String? serverUrl, DeviceState? device, DateTime? receivedAt, DateTime? lastContactAt, String? pairCode, bool manualLock, bool maintenanceUnlock, PcNotice? notice, String? error
});


$DeviceStateCopyWith<$Res>? get device;$PcNoticeCopyWith<$Res>? get notice;

}
/// @nodoc
class _$PcViewStateCopyWithImpl<$Res>
    implements $PcViewStateCopyWith<$Res> {
  _$PcViewStateCopyWithImpl(this._self, this._then);

  final PcViewState _self;
  final $Res Function(PcViewState) _then;

/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? link = null,Object? serverUrl = freezed,Object? device = freezed,Object? receivedAt = freezed,Object? lastContactAt = freezed,Object? pairCode = freezed,Object? manualLock = null,Object? maintenanceUnlock = null,Object? notice = freezed,Object? error = freezed,}) {
  return _then(PcViewState(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as LinkStatus,serverUrl: freezed == serverUrl ? _self.serverUrl : serverUrl // ignore: cast_nullable_to_non_nullable
as String?,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceState?,receivedAt: freezed == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastContactAt: freezed == lastContactAt ? _self.lastContactAt : lastContactAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,manualLock: null == manualLock ? _self.manualLock : manualLock // ignore: cast_nullable_to_non_nullable
as bool,maintenanceUnlock: null == maintenanceUnlock ? _self.maintenanceUnlock : maintenanceUnlock // ignore: cast_nullable_to_non_nullable
as bool,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as PcNotice?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of PcViewState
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
}/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PcNoticeCopyWith<$Res>? get notice {
    if (_self.notice == null) {
    return null;
  }

  return $PcNoticeCopyWith<$Res>(_self.notice!, (value) {
    return _then(_self.copyWith(notice: value));
  });
}
}


/// Adds pattern-matching-related methods to [PcViewState].
extension PcViewStatePatterns on PcViewState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PcViewState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PcViewState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PcViewState value)  $default,){
final _that = this;
switch (_that) {
case _PcViewState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PcViewState value)?  $default,){
final _that = this;
switch (_that) {
case _PcViewState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  DateTime? lastContactAt,  String? pairCode,  bool manualLock,  bool maintenanceUnlock,  PcNotice? notice,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PcViewState() when $default != null:
return $default(_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.lastContactAt,_that.pairCode,_that.manualLock,_that.maintenanceUnlock,_that.notice,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  DateTime? lastContactAt,  String? pairCode,  bool manualLock,  bool maintenanceUnlock,  PcNotice? notice,  String? error)  $default,) {final _that = this;
switch (_that) {
case _PcViewState():
return $default(_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.lastContactAt,_that.pairCode,_that.manualLock,_that.maintenanceUnlock,_that.notice,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LinkStatus link,  String? serverUrl,  DeviceState? device,  DateTime? receivedAt,  DateTime? lastContactAt,  String? pairCode,  bool manualLock,  bool maintenanceUnlock,  PcNotice? notice,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _PcViewState() when $default != null:
return $default(_that.link,_that.serverUrl,_that.device,_that.receivedAt,_that.lastContactAt,_that.pairCode,_that.manualLock,_that.maintenanceUnlock,_that.notice,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _PcViewState extends PcViewState {
  const _PcViewState({this.link = LinkStatus.connecting, this.serverUrl, this.device, this.receivedAt, this.lastContactAt, this.pairCode, this.manualLock = false, this.maintenanceUnlock = false, this.notice, this.error}): super._();
  

@override@JsonKey() final  LinkStatus link;
@override final  String? serverUrl;
/// `state` terakhir dari server (atau dari potret tersimpan saat boot offline).
@override final  DeviceState? device;
/// `DateTime.now()` lokal saat [device] diterima.
@override final  DateTime? receivedAt;
/// Kontak terakhir yang berhasil dengan server (WS/REST).
@override final  DateTime? lastContactAt;
@override final  String? pairCode;
/// Kasir menekan "Kunci" — berlaku sampai sesi berikutnya / "Buka".
@override@JsonKey() final  bool manualLock;
/// Kasir menekan "Buka untuk perawatan" (stasiun tanpa sesi).
@override@JsonKey() final  bool maintenanceUnlock;
@override final  PcNotice? notice;
@override final  String? error;

/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PcViewStateCopyWith<_PcViewState> get copyWith => __$PcViewStateCopyWithImpl<_PcViewState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PcViewState&&(identical(other.link, link) || other.link == link)&&(identical(other.serverUrl, serverUrl) || other.serverUrl == serverUrl)&&(identical(other.device, device) || other.device == device)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.lastContactAt, lastContactAt) || other.lastContactAt == lastContactAt)&&(identical(other.pairCode, pairCode) || other.pairCode == pairCode)&&(identical(other.manualLock, manualLock) || other.manualLock == manualLock)&&(identical(other.maintenanceUnlock, maintenanceUnlock) || other.maintenanceUnlock == maintenanceUnlock)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,link,serverUrl,device,receivedAt,lastContactAt,pairCode,manualLock,maintenanceUnlock,notice,error);
}

@override
String toString() {
    return 'PcViewState(link: $link, serverUrl: $serverUrl, device: $device, receivedAt: $receivedAt, lastContactAt: $lastContactAt, pairCode: $pairCode, manualLock: $manualLock, maintenanceUnlock: $maintenanceUnlock, notice: $notice, error: $error)';
}


}

/// @nodoc
abstract mixin class _$PcViewStateCopyWith<$Res> implements $PcViewStateCopyWith<$Res> {
  factory _$PcViewStateCopyWith(_PcViewState value, $Res Function(_PcViewState) _then) = __$PcViewStateCopyWithImpl;
@override @useResult
$Res call({
 LinkStatus link, String? serverUrl, DeviceState? device, DateTime? receivedAt, DateTime? lastContactAt, String? pairCode, bool manualLock, bool maintenanceUnlock, PcNotice? notice, String? error
});


@override $DeviceStateCopyWith<$Res>? get device;@override $PcNoticeCopyWith<$Res>? get notice;

}
/// @nodoc
class __$PcViewStateCopyWithImpl<$Res>
    implements _$PcViewStateCopyWith<$Res> {
  __$PcViewStateCopyWithImpl(this._self, this._then);

  final _PcViewState _self;
  final $Res Function(_PcViewState) _then;

/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? link = null,Object? serverUrl = freezed,Object? device = freezed,Object? receivedAt = freezed,Object? lastContactAt = freezed,Object? pairCode = freezed,Object? manualLock = null,Object? maintenanceUnlock = null,Object? notice = freezed,Object? error = freezed,}) {
  return _then(_PcViewState(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as LinkStatus,serverUrl: freezed == serverUrl ? _self.serverUrl : serverUrl // ignore: cast_nullable_to_non_nullable
as String?,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceState?,receivedAt: freezed == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastContactAt: freezed == lastContactAt ? _self.lastContactAt : lastContactAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,manualLock: null == manualLock ? _self.manualLock : manualLock // ignore: cast_nullable_to_non_nullable
as bool,maintenanceUnlock: null == maintenanceUnlock ? _self.maintenanceUnlock : maintenanceUnlock // ignore: cast_nullable_to_non_nullable
as bool,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as PcNotice?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of PcViewState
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
}/// Create a copy of PcViewState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PcNoticeCopyWith<$Res>? get notice {
    if (_self.notice == null) {
    return null;
  }

  return $PcNoticeCopyWith<$Res>(_self.notice!, (value) {
    return _then(_self.copyWith(notice: value));
  });
}
}

// dart format on
