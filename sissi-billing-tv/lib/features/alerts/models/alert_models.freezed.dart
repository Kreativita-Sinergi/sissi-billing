// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'alert_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AlertsState {

/// Peringatan dari server (`warning`) — sorotan sementara.
 WarningAlert? get warning;/// Nama besar yang dikedipkan (`identify`).
 String? get identifyName; MessageAlert? get message; ToastAlert? get toast;
/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AlertsStateCopyWith<AlertsState> get copyWith => _$AlertsStateCopyWithImpl<AlertsState>(this as AlertsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AlertsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AlertsState&&(identical(other.warning, _this.warning) || other.warning == _this.warning)&&(identical(other.identifyName, _this.identifyName) || other.identifyName == _this.identifyName)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.toast, _this.toast) || other.toast == _this.toast));
}


@override
int get hashCode {
  final _this = this as AlertsState;
  return Object.hash(runtimeType,_this.warning,_this.identifyName,_this.message,_this.toast);
}

@override
String toString() {
  final _this = this as AlertsState;
  return 'AlertsState(warning: ${_this.warning}, identifyName: ${_this.identifyName}, message: ${_this.message}, toast: ${_this.toast})';
}


}

/// @nodoc
abstract mixin class $AlertsStateCopyWith<$Res>  {
  factory $AlertsStateCopyWith(AlertsState value, $Res Function(AlertsState) _then) = _$AlertsStateCopyWithImpl;
@useResult
$Res call({
 WarningAlert? warning, String? identifyName, MessageAlert? message, ToastAlert? toast
});


$WarningAlertCopyWith<$Res>? get warning;$MessageAlertCopyWith<$Res>? get message;$ToastAlertCopyWith<$Res>? get toast;

}
/// @nodoc
class _$AlertsStateCopyWithImpl<$Res>
    implements $AlertsStateCopyWith<$Res> {
  _$AlertsStateCopyWithImpl(this._self, this._then);

  final AlertsState _self;
  final $Res Function(AlertsState) _then;

/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? warning = freezed,Object? identifyName = freezed,Object? message = freezed,Object? toast = freezed,}) {
  return _then(AlertsState(
warning: freezed == warning ? _self.warning : warning // ignore: cast_nullable_to_non_nullable
as WarningAlert?,identifyName: freezed == identifyName ? _self.identifyName : identifyName // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as MessageAlert?,toast: freezed == toast ? _self.toast : toast // ignore: cast_nullable_to_non_nullable
as ToastAlert?,
  ));
}
/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WarningAlertCopyWith<$Res>? get warning {
    if (_self.warning == null) {
    return null;
  }

  return $WarningAlertCopyWith<$Res>(_self.warning!, (value) {
    return _then(_self.copyWith(warning: value));
  });
}/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MessageAlertCopyWith<$Res>? get message {
    if (_self.message == null) {
    return null;
  }

  return $MessageAlertCopyWith<$Res>(_self.message!, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ToastAlertCopyWith<$Res>? get toast {
    if (_self.toast == null) {
    return null;
  }

  return $ToastAlertCopyWith<$Res>(_self.toast!, (value) {
    return _then(_self.copyWith(toast: value));
  });
}
}


/// Adds pattern-matching-related methods to [AlertsState].
extension AlertsStatePatterns on AlertsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AlertsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AlertsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AlertsState value)  $default,){
final _that = this;
switch (_that) {
case _AlertsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AlertsState value)?  $default,){
final _that = this;
switch (_that) {
case _AlertsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WarningAlert? warning,  String? identifyName,  MessageAlert? message,  ToastAlert? toast)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AlertsState() when $default != null:
return $default(_that.warning,_that.identifyName,_that.message,_that.toast);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WarningAlert? warning,  String? identifyName,  MessageAlert? message,  ToastAlert? toast)  $default,) {final _that = this;
switch (_that) {
case _AlertsState():
return $default(_that.warning,_that.identifyName,_that.message,_that.toast);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WarningAlert? warning,  String? identifyName,  MessageAlert? message,  ToastAlert? toast)?  $default,) {final _that = this;
switch (_that) {
case _AlertsState() when $default != null:
return $default(_that.warning,_that.identifyName,_that.message,_that.toast);case _:
  return null;

}
}

}

/// @nodoc


class _AlertsState implements AlertsState {
  const _AlertsState({this.warning, this.identifyName, this.message, this.toast});
  

/// Peringatan dari server (`warning`) — sorotan sementara.
@override final  WarningAlert? warning;
/// Nama besar yang dikedipkan (`identify`).
@override final  String? identifyName;
@override final  MessageAlert? message;
@override final  ToastAlert? toast;

/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AlertsStateCopyWith<_AlertsState> get copyWith => __$AlertsStateCopyWithImpl<_AlertsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AlertsState&&(identical(other.warning, warning) || other.warning == warning)&&(identical(other.identifyName, identifyName) || other.identifyName == identifyName)&&(identical(other.message, message) || other.message == message)&&(identical(other.toast, toast) || other.toast == toast));
}


@override
int get hashCode {
    return Object.hash(runtimeType,warning,identifyName,message,toast);
}

@override
String toString() {
    return 'AlertsState(warning: $warning, identifyName: $identifyName, message: $message, toast: $toast)';
}


}

/// @nodoc
abstract mixin class _$AlertsStateCopyWith<$Res> implements $AlertsStateCopyWith<$Res> {
  factory _$AlertsStateCopyWith(_AlertsState value, $Res Function(_AlertsState) _then) = __$AlertsStateCopyWithImpl;
@override @useResult
$Res call({
 WarningAlert? warning, String? identifyName, MessageAlert? message, ToastAlert? toast
});


@override $WarningAlertCopyWith<$Res>? get warning;@override $MessageAlertCopyWith<$Res>? get message;@override $ToastAlertCopyWith<$Res>? get toast;

}
/// @nodoc
class __$AlertsStateCopyWithImpl<$Res>
    implements _$AlertsStateCopyWith<$Res> {
  __$AlertsStateCopyWithImpl(this._self, this._then);

  final _AlertsState _self;
  final $Res Function(_AlertsState) _then;

/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? warning = freezed,Object? identifyName = freezed,Object? message = freezed,Object? toast = freezed,}) {
  return _then(_AlertsState(
warning: freezed == warning ? _self.warning : warning // ignore: cast_nullable_to_non_nullable
as WarningAlert?,identifyName: freezed == identifyName ? _self.identifyName : identifyName // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as MessageAlert?,toast: freezed == toast ? _self.toast : toast // ignore: cast_nullable_to_non_nullable
as ToastAlert?,
  ));
}

/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WarningAlertCopyWith<$Res>? get warning {
    if (_self.warning == null) {
    return null;
  }

  return $WarningAlertCopyWith<$Res>(_self.warning!, (value) {
    return _then(_self.copyWith(warning: value));
  });
}/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MessageAlertCopyWith<$Res>? get message {
    if (_self.message == null) {
    return null;
  }

  return $MessageAlertCopyWith<$Res>(_self.message!, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of AlertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ToastAlertCopyWith<$Res>? get toast {
    if (_self.toast == null) {
    return null;
  }

  return $ToastAlertCopyWith<$Res>(_self.toast!, (value) {
    return _then(_self.copyWith(toast: value));
  });
}
}

/// @nodoc
mixin _$WarningAlert {

 int get id; int get minutesLeft;
/// Create a copy of WarningAlert
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WarningAlertCopyWith<WarningAlert> get copyWith => _$WarningAlertCopyWithImpl<WarningAlert>(this as WarningAlert, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WarningAlert;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WarningAlert&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.minutesLeft, _this.minutesLeft) || other.minutesLeft == _this.minutesLeft));
}


@override
int get hashCode {
  final _this = this as WarningAlert;
  return Object.hash(runtimeType,_this.id,_this.minutesLeft);
}

@override
String toString() {
  final _this = this as WarningAlert;
  return 'WarningAlert(id: ${_this.id}, minutesLeft: ${_this.minutesLeft})';
}


}

/// @nodoc
abstract mixin class $WarningAlertCopyWith<$Res>  {
  factory $WarningAlertCopyWith(WarningAlert value, $Res Function(WarningAlert) _then) = _$WarningAlertCopyWithImpl;
@useResult
$Res call({
 int id, int minutesLeft
});




}
/// @nodoc
class _$WarningAlertCopyWithImpl<$Res>
    implements $WarningAlertCopyWith<$Res> {
  _$WarningAlertCopyWithImpl(this._self, this._then);

  final WarningAlert _self;
  final $Res Function(WarningAlert) _then;

/// Create a copy of WarningAlert
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? minutesLeft = null,}) {
  return _then(WarningAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,minutesLeft: null == minutesLeft ? _self.minutesLeft : minutesLeft // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [WarningAlert].
extension WarningAlertPatterns on WarningAlert {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WarningAlert value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WarningAlert() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WarningAlert value)  $default,){
final _that = this;
switch (_that) {
case _WarningAlert():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WarningAlert value)?  $default,){
final _that = this;
switch (_that) {
case _WarningAlert() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  int minutesLeft)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WarningAlert() when $default != null:
return $default(_that.id,_that.minutesLeft);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  int minutesLeft)  $default,) {final _that = this;
switch (_that) {
case _WarningAlert():
return $default(_that.id,_that.minutesLeft);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  int minutesLeft)?  $default,) {final _that = this;
switch (_that) {
case _WarningAlert() when $default != null:
return $default(_that.id,_that.minutesLeft);case _:
  return null;

}
}

}

/// @nodoc


class _WarningAlert implements WarningAlert {
  const _WarningAlert({required this.id, required this.minutesLeft});
  

@override final  int id;
@override final  int minutesLeft;

/// Create a copy of WarningAlert
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WarningAlertCopyWith<_WarningAlert> get copyWith => __$WarningAlertCopyWithImpl<_WarningAlert>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WarningAlert&&(identical(other.id, id) || other.id == id)&&(identical(other.minutesLeft, minutesLeft) || other.minutesLeft == minutesLeft));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,minutesLeft);
}

@override
String toString() {
    return 'WarningAlert(id: $id, minutesLeft: $minutesLeft)';
}


}

/// @nodoc
abstract mixin class _$WarningAlertCopyWith<$Res> implements $WarningAlertCopyWith<$Res> {
  factory _$WarningAlertCopyWith(_WarningAlert value, $Res Function(_WarningAlert) _then) = __$WarningAlertCopyWithImpl;
@override @useResult
$Res call({
 int id, int minutesLeft
});




}
/// @nodoc
class __$WarningAlertCopyWithImpl<$Res>
    implements _$WarningAlertCopyWith<$Res> {
  __$WarningAlertCopyWithImpl(this._self, this._then);

  final _WarningAlert _self;
  final $Res Function(_WarningAlert) _then;

/// Create a copy of WarningAlert
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? minutesLeft = null,}) {
  return _then(_WarningAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,minutesLeft: null == minutesLeft ? _self.minutesLeft : minutesLeft // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$MessageAlert {

 int get id; String get text; String get from;
/// Create a copy of MessageAlert
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessageAlertCopyWith<MessageAlert> get copyWith => _$MessageAlertCopyWithImpl<MessageAlert>(this as MessageAlert, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessageAlert;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessageAlert&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.from, _this.from) || other.from == _this.from));
}


@override
int get hashCode {
  final _this = this as MessageAlert;
  return Object.hash(runtimeType,_this.id,_this.text,_this.from);
}

@override
String toString() {
  final _this = this as MessageAlert;
  return 'MessageAlert(id: ${_this.id}, text: ${_this.text}, from: ${_this.from})';
}


}

/// @nodoc
abstract mixin class $MessageAlertCopyWith<$Res>  {
  factory $MessageAlertCopyWith(MessageAlert value, $Res Function(MessageAlert) _then) = _$MessageAlertCopyWithImpl;
@useResult
$Res call({
 int id, String text, String from
});




}
/// @nodoc
class _$MessageAlertCopyWithImpl<$Res>
    implements $MessageAlertCopyWith<$Res> {
  _$MessageAlertCopyWithImpl(this._self, this._then);

  final MessageAlert _self;
  final $Res Function(MessageAlert) _then;

/// Create a copy of MessageAlert
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? text = null,Object? from = null,}) {
  return _then(MessageAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [MessageAlert].
extension MessageAlertPatterns on MessageAlert {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MessageAlert value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MessageAlert() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MessageAlert value)  $default,){
final _that = this;
switch (_that) {
case _MessageAlert():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MessageAlert value)?  $default,){
final _that = this;
switch (_that) {
case _MessageAlert() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String text,  String from)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MessageAlert() when $default != null:
return $default(_that.id,_that.text,_that.from);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String text,  String from)  $default,) {final _that = this;
switch (_that) {
case _MessageAlert():
return $default(_that.id,_that.text,_that.from);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String text,  String from)?  $default,) {final _that = this;
switch (_that) {
case _MessageAlert() when $default != null:
return $default(_that.id,_that.text,_that.from);case _:
  return null;

}
}

}

/// @nodoc


class _MessageAlert implements MessageAlert {
  const _MessageAlert({required this.id, required this.text, this.from = ''});
  

@override final  int id;
@override final  String text;
@override@JsonKey() final  String from;

/// Create a copy of MessageAlert
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MessageAlertCopyWith<_MessageAlert> get copyWith => __$MessageAlertCopyWithImpl<_MessageAlert>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MessageAlert&&(identical(other.id, id) || other.id == id)&&(identical(other.text, text) || other.text == text)&&(identical(other.from, from) || other.from == from));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,text,from);
}

@override
String toString() {
    return 'MessageAlert(id: $id, text: $text, from: $from)';
}


}

/// @nodoc
abstract mixin class _$MessageAlertCopyWith<$Res> implements $MessageAlertCopyWith<$Res> {
  factory _$MessageAlertCopyWith(_MessageAlert value, $Res Function(_MessageAlert) _then) = __$MessageAlertCopyWithImpl;
@override @useResult
$Res call({
 int id, String text, String from
});




}
/// @nodoc
class __$MessageAlertCopyWithImpl<$Res>
    implements _$MessageAlertCopyWith<$Res> {
  __$MessageAlertCopyWithImpl(this._self, this._then);

  final _MessageAlert _self;
  final $Res Function(_MessageAlert) _then;

/// Create a copy of MessageAlert
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? text = null,Object? from = null,}) {
  return _then(_MessageAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$ToastAlert {

 int get id; String get text; ToastTone get tone;
/// Create a copy of ToastAlert
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ToastAlertCopyWith<ToastAlert> get copyWith => _$ToastAlertCopyWithImpl<ToastAlert>(this as ToastAlert, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ToastAlert;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ToastAlert&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.tone, _this.tone) || other.tone == _this.tone));
}


@override
int get hashCode {
  final _this = this as ToastAlert;
  return Object.hash(runtimeType,_this.id,_this.text,_this.tone);
}

@override
String toString() {
  final _this = this as ToastAlert;
  return 'ToastAlert(id: ${_this.id}, text: ${_this.text}, tone: ${_this.tone})';
}


}

/// @nodoc
abstract mixin class $ToastAlertCopyWith<$Res>  {
  factory $ToastAlertCopyWith(ToastAlert value, $Res Function(ToastAlert) _then) = _$ToastAlertCopyWithImpl;
@useResult
$Res call({
 int id, String text, ToastTone tone
});




}
/// @nodoc
class _$ToastAlertCopyWithImpl<$Res>
    implements $ToastAlertCopyWith<$Res> {
  _$ToastAlertCopyWithImpl(this._self, this._then);

  final ToastAlert _self;
  final $Res Function(ToastAlert) _then;

/// Create a copy of ToastAlert
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? text = null,Object? tone = null,}) {
  return _then(ToastAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,tone: null == tone ? _self.tone : tone // ignore: cast_nullable_to_non_nullable
as ToastTone,
  ));
}

}


/// Adds pattern-matching-related methods to [ToastAlert].
extension ToastAlertPatterns on ToastAlert {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ToastAlert value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ToastAlert() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ToastAlert value)  $default,){
final _that = this;
switch (_that) {
case _ToastAlert():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ToastAlert value)?  $default,){
final _that = this;
switch (_that) {
case _ToastAlert() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String text,  ToastTone tone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ToastAlert() when $default != null:
return $default(_that.id,_that.text,_that.tone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String text,  ToastTone tone)  $default,) {final _that = this;
switch (_that) {
case _ToastAlert():
return $default(_that.id,_that.text,_that.tone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String text,  ToastTone tone)?  $default,) {final _that = this;
switch (_that) {
case _ToastAlert() when $default != null:
return $default(_that.id,_that.text,_that.tone);case _:
  return null;

}
}

}

/// @nodoc


class _ToastAlert implements ToastAlert {
  const _ToastAlert({required this.id, required this.text, this.tone = ToastTone.info});
  

@override final  int id;
@override final  String text;
@override@JsonKey() final  ToastTone tone;

/// Create a copy of ToastAlert
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ToastAlertCopyWith<_ToastAlert> get copyWith => __$ToastAlertCopyWithImpl<_ToastAlert>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ToastAlert&&(identical(other.id, id) || other.id == id)&&(identical(other.text, text) || other.text == text)&&(identical(other.tone, tone) || other.tone == tone));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,text,tone);
}

@override
String toString() {
    return 'ToastAlert(id: $id, text: $text, tone: $tone)';
}


}

/// @nodoc
abstract mixin class _$ToastAlertCopyWith<$Res> implements $ToastAlertCopyWith<$Res> {
  factory _$ToastAlertCopyWith(_ToastAlert value, $Res Function(_ToastAlert) _then) = __$ToastAlertCopyWithImpl;
@override @useResult
$Res call({
 int id, String text, ToastTone tone
});




}
/// @nodoc
class __$ToastAlertCopyWithImpl<$Res>
    implements _$ToastAlertCopyWith<$Res> {
  __$ToastAlertCopyWithImpl(this._self, this._then);

  final _ToastAlert _self;
  final $Res Function(_ToastAlert) _then;

/// Create a copy of ToastAlert
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? text = null,Object? tone = null,}) {
  return _then(_ToastAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,tone: null == tone ? _self.tone : tone // ignore: cast_nullable_to_non_nullable
as ToastTone,
  ));
}


}

// dart format on
