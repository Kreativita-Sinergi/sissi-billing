// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'setup_controller.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SetupState {

 bool get searching; List<DiscoveredServer> get servers; String get manualInput; bool get connecting; String? get error;
/// Create a copy of SetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetupStateCopyWith<SetupState> get copyWith => _$SetupStateCopyWithImpl<SetupState>(this as SetupState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SetupState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetupState&&(identical(other.searching, _this.searching) || other.searching == _this.searching)&&const DeepCollectionEquality().equals(other.servers, _this.servers)&&(identical(other.manualInput, _this.manualInput) || other.manualInput == _this.manualInput)&&(identical(other.connecting, _this.connecting) || other.connecting == _this.connecting)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as SetupState;
  return Object.hash(runtimeType,_this.searching,const DeepCollectionEquality().hash(_this.servers),_this.manualInput,_this.connecting,_this.error);
}

@override
String toString() {
  final _this = this as SetupState;
  return 'SetupState(searching: ${_this.searching}, servers: ${_this.servers}, manualInput: ${_this.manualInput}, connecting: ${_this.connecting}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $SetupStateCopyWith<$Res>  {
  factory $SetupStateCopyWith(SetupState value, $Res Function(SetupState) _then) = _$SetupStateCopyWithImpl;
@useResult
$Res call({
 bool searching, List<DiscoveredServer> servers, String manualInput, bool connecting, String? error
});




}
/// @nodoc
class _$SetupStateCopyWithImpl<$Res>
    implements $SetupStateCopyWith<$Res> {
  _$SetupStateCopyWithImpl(this._self, this._then);

  final SetupState _self;
  final $Res Function(SetupState) _then;

/// Create a copy of SetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? searching = null,Object? servers = null,Object? manualInput = null,Object? connecting = null,Object? error = freezed,}) {
  return _then(SetupState(
searching: null == searching ? _self.searching : searching // ignore: cast_nullable_to_non_nullable
as bool,servers: null == servers ? _self.servers : servers // ignore: cast_nullable_to_non_nullable
as List<DiscoveredServer>,manualInput: null == manualInput ? _self.manualInput : manualInput // ignore: cast_nullable_to_non_nullable
as String,connecting: null == connecting ? _self.connecting : connecting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SetupState].
extension SetupStatePatterns on SetupState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SetupState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SetupState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SetupState value)  $default,){
final _that = this;
switch (_that) {
case _SetupState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SetupState value)?  $default,){
final _that = this;
switch (_that) {
case _SetupState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool searching,  List<DiscoveredServer> servers,  String manualInput,  bool connecting,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SetupState() when $default != null:
return $default(_that.searching,_that.servers,_that.manualInput,_that.connecting,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool searching,  List<DiscoveredServer> servers,  String manualInput,  bool connecting,  String? error)  $default,) {final _that = this;
switch (_that) {
case _SetupState():
return $default(_that.searching,_that.servers,_that.manualInput,_that.connecting,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool searching,  List<DiscoveredServer> servers,  String manualInput,  bool connecting,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _SetupState() when $default != null:
return $default(_that.searching,_that.servers,_that.manualInput,_that.connecting,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _SetupState implements SetupState {
  const _SetupState({this.searching = false,  List<DiscoveredServer> servers = const <DiscoveredServer>[], this.manualInput = '', this.connecting = false, this.error}): _servers = servers;
  

@override@JsonKey() final  bool searching;
 final  List<DiscoveredServer> _servers;
@override@JsonKey() List<DiscoveredServer> get servers {
  if (_servers is EqualUnmodifiableListView) return _servers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_servers);
}

@override@JsonKey() final  String manualInput;
@override@JsonKey() final  bool connecting;
@override final  String? error;

/// Create a copy of SetupState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetupStateCopyWith<_SetupState> get copyWith => __$SetupStateCopyWithImpl<_SetupState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetupState&&(identical(other.searching, searching) || other.searching == searching)&&const DeepCollectionEquality().equals(other.servers, _servers)&&(identical(other.manualInput, manualInput) || other.manualInput == manualInput)&&(identical(other.connecting, connecting) || other.connecting == connecting)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,searching,const DeepCollectionEquality().hash(_servers),manualInput,connecting,error);
}

@override
String toString() {
    return 'SetupState(searching: $searching, servers: $servers, manualInput: $manualInput, connecting: $connecting, error: $error)';
}


}

/// @nodoc
abstract mixin class _$SetupStateCopyWith<$Res> implements $SetupStateCopyWith<$Res> {
  factory _$SetupStateCopyWith(_SetupState value, $Res Function(_SetupState) _then) = __$SetupStateCopyWithImpl;
@override @useResult
$Res call({
 bool searching, List<DiscoveredServer> servers, String manualInput, bool connecting, String? error
});




}
/// @nodoc
class __$SetupStateCopyWithImpl<$Res>
    implements _$SetupStateCopyWith<$Res> {
  __$SetupStateCopyWithImpl(this._self, this._then);

  final _SetupState _self;
  final $Res Function(_SetupState) _then;

/// Create a copy of SetupState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? searching = null,Object? servers = null,Object? manualInput = null,Object? connecting = null,Object? error = freezed,}) {
  return _then(_SetupState(
searching: null == searching ? _self.searching : searching // ignore: cast_nullable_to_non_nullable
as bool,servers: null == servers ? _self._servers : servers // ignore: cast_nullable_to_non_nullable
as List<DiscoveredServer>,manualInput: null == manualInput ? _self.manualInput : manualInput // ignore: cast_nullable_to_non_nullable
as String,connecting: null == connecting ? _self.connecting : connecting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
