// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DeviceState {

 String get deviceId; String get deviceName; bool get paired; String? get pairCode; String get businessName; String get idleMessage; int get warnBeforeMinutes;/// Input HDMI pilihan kasir untuk "Mulai Main"; kosong = HDMI pertama.
 String get hdmiInputId;/// Cara memindahkan TV bila aplikasi ini berjalan di STB / TV box.
 TvControl get tvControl; Station? get station; List<RentalPackage> get packages; List<Product> get products;/// Background layar pilihan rental.
 TvBackground get tvBackground; DateTime get serverTime;/// Zona waktu server (menit dari UTC), dibaca dari string `server_time`.
/// Dipakai agar jam di layar mengikuti jam kasir, bukan zona waktu TV.
@JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false) int? get serverUtcOffsetMinutes;
/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceStateCopyWith<DeviceState> get copyWith => _$DeviceStateCopyWithImpl<DeviceState>(this as DeviceState, _$identity);

  /// Serializes this DeviceState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceState&&(identical(other.deviceId, _this.deviceId) || other.deviceId == _this.deviceId)&&(identical(other.deviceName, _this.deviceName) || other.deviceName == _this.deviceName)&&(identical(other.paired, _this.paired) || other.paired == _this.paired)&&(identical(other.pairCode, _this.pairCode) || other.pairCode == _this.pairCode)&&(identical(other.businessName, _this.businessName) || other.businessName == _this.businessName)&&(identical(other.idleMessage, _this.idleMessage) || other.idleMessage == _this.idleMessage)&&(identical(other.warnBeforeMinutes, _this.warnBeforeMinutes) || other.warnBeforeMinutes == _this.warnBeforeMinutes)&&(identical(other.hdmiInputId, _this.hdmiInputId) || other.hdmiInputId == _this.hdmiInputId)&&(identical(other.tvControl, _this.tvControl) || other.tvControl == _this.tvControl)&&(identical(other.station, _this.station) || other.station == _this.station)&&const DeepCollectionEquality().equals(other.packages, _this.packages)&&const DeepCollectionEquality().equals(other.products, _this.products)&&(identical(other.tvBackground, _this.tvBackground) || other.tvBackground == _this.tvBackground)&&(identical(other.serverTime, _this.serverTime) || other.serverTime == _this.serverTime)&&(identical(other.serverUtcOffsetMinutes, _this.serverUtcOffsetMinutes) || other.serverUtcOffsetMinutes == _this.serverUtcOffsetMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceState;
  return Object.hash(runtimeType,_this.deviceId,_this.deviceName,_this.paired,_this.pairCode,_this.businessName,_this.idleMessage,_this.warnBeforeMinutes,_this.hdmiInputId,_this.tvControl,_this.station,const DeepCollectionEquality().hash(_this.packages),const DeepCollectionEquality().hash(_this.products),_this.tvBackground,_this.serverTime,_this.serverUtcOffsetMinutes);
}

@override
String toString() {
  final _this = this as DeviceState;
  return 'DeviceState(deviceId: ${_this.deviceId}, deviceName: ${_this.deviceName}, paired: ${_this.paired}, pairCode: ${_this.pairCode}, businessName: ${_this.businessName}, idleMessage: ${_this.idleMessage}, warnBeforeMinutes: ${_this.warnBeforeMinutes}, hdmiInputId: ${_this.hdmiInputId}, tvControl: ${_this.tvControl}, station: ${_this.station}, packages: ${_this.packages}, products: ${_this.products}, tvBackground: ${_this.tvBackground}, serverTime: ${_this.serverTime}, serverUtcOffsetMinutes: ${_this.serverUtcOffsetMinutes})';
}


}

/// @nodoc
abstract mixin class $DeviceStateCopyWith<$Res>  {
  factory $DeviceStateCopyWith(DeviceState value, $Res Function(DeviceState) _then) = _$DeviceStateCopyWithImpl;
@useResult
$Res call({
 String deviceId, String deviceName, bool paired, String? pairCode, String businessName, String idleMessage, int warnBeforeMinutes, String hdmiInputId, TvControl tvControl, Station? station, List<RentalPackage> packages, List<Product> products, TvBackground tvBackground, DateTime serverTime,@JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false) int? serverUtcOffsetMinutes
});


$TvControlCopyWith<$Res> get tvControl;$StationCopyWith<$Res>? get station;$TvBackgroundCopyWith<$Res> get tvBackground;

}
/// @nodoc
class _$DeviceStateCopyWithImpl<$Res>
    implements $DeviceStateCopyWith<$Res> {
  _$DeviceStateCopyWithImpl(this._self, this._then);

  final DeviceState _self;
  final $Res Function(DeviceState) _then;

/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deviceId = null,Object? deviceName = null,Object? paired = null,Object? pairCode = freezed,Object? businessName = null,Object? idleMessage = null,Object? warnBeforeMinutes = null,Object? hdmiInputId = null,Object? tvControl = null,Object? station = freezed,Object? packages = null,Object? products = null,Object? tvBackground = null,Object? serverTime = null,Object? serverUtcOffsetMinutes = freezed,}) {
  return _then(DeviceState(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,deviceName: null == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String,paired: null == paired ? _self.paired : paired // ignore: cast_nullable_to_non_nullable
as bool,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,idleMessage: null == idleMessage ? _self.idleMessage : idleMessage // ignore: cast_nullable_to_non_nullable
as String,warnBeforeMinutes: null == warnBeforeMinutes ? _self.warnBeforeMinutes : warnBeforeMinutes // ignore: cast_nullable_to_non_nullable
as int,hdmiInputId: null == hdmiInputId ? _self.hdmiInputId : hdmiInputId // ignore: cast_nullable_to_non_nullable
as String,tvControl: null == tvControl ? _self.tvControl : tvControl // ignore: cast_nullable_to_non_nullable
as TvControl,station: freezed == station ? _self.station : station // ignore: cast_nullable_to_non_nullable
as Station?,packages: null == packages ? _self.packages : packages // ignore: cast_nullable_to_non_nullable
as List<RentalPackage>,products: null == products ? _self.products : products // ignore: cast_nullable_to_non_nullable
as List<Product>,tvBackground: null == tvBackground ? _self.tvBackground : tvBackground // ignore: cast_nullable_to_non_nullable
as TvBackground,serverTime: null == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime,serverUtcOffsetMinutes: freezed == serverUtcOffsetMinutes ? _self.serverUtcOffsetMinutes : serverUtcOffsetMinutes // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TvControlCopyWith<$Res> get tvControl {
  
  return $TvControlCopyWith<$Res>(_self.tvControl, (value) {
    return _then(_self.copyWith(tvControl: value));
  });
}/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StationCopyWith<$Res>? get station {
    if (_self.station == null) {
    return null;
  }

  return $StationCopyWith<$Res>(_self.station!, (value) {
    return _then(_self.copyWith(station: value));
  });
}/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TvBackgroundCopyWith<$Res> get tvBackground {
  
  return $TvBackgroundCopyWith<$Res>(_self.tvBackground, (value) {
    return _then(_self.copyWith(tvBackground: value));
  });
}
}


/// Adds pattern-matching-related methods to [DeviceState].
extension DeviceStatePatterns on DeviceState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceState value)  $default,){
final _that = this;
switch (_that) {
case _DeviceState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceState value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String deviceId,  String deviceName,  bool paired,  String? pairCode,  String businessName,  String idleMessage,  int warnBeforeMinutes,  String hdmiInputId,  TvControl tvControl,  Station? station,  List<RentalPackage> packages,  List<Product> products,  TvBackground tvBackground,  DateTime serverTime, @JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false)  int? serverUtcOffsetMinutes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceState() when $default != null:
return $default(_that.deviceId,_that.deviceName,_that.paired,_that.pairCode,_that.businessName,_that.idleMessage,_that.warnBeforeMinutes,_that.hdmiInputId,_that.tvControl,_that.station,_that.packages,_that.products,_that.tvBackground,_that.serverTime,_that.serverUtcOffsetMinutes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String deviceId,  String deviceName,  bool paired,  String? pairCode,  String businessName,  String idleMessage,  int warnBeforeMinutes,  String hdmiInputId,  TvControl tvControl,  Station? station,  List<RentalPackage> packages,  List<Product> products,  TvBackground tvBackground,  DateTime serverTime, @JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false)  int? serverUtcOffsetMinutes)  $default,) {final _that = this;
switch (_that) {
case _DeviceState():
return $default(_that.deviceId,_that.deviceName,_that.paired,_that.pairCode,_that.businessName,_that.idleMessage,_that.warnBeforeMinutes,_that.hdmiInputId,_that.tvControl,_that.station,_that.packages,_that.products,_that.tvBackground,_that.serverTime,_that.serverUtcOffsetMinutes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String deviceId,  String deviceName,  bool paired,  String? pairCode,  String businessName,  String idleMessage,  int warnBeforeMinutes,  String hdmiInputId,  TvControl tvControl,  Station? station,  List<RentalPackage> packages,  List<Product> products,  TvBackground tvBackground,  DateTime serverTime, @JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false)  int? serverUtcOffsetMinutes)?  $default,) {final _that = this;
switch (_that) {
case _DeviceState() when $default != null:
return $default(_that.deviceId,_that.deviceName,_that.paired,_that.pairCode,_that.businessName,_that.idleMessage,_that.warnBeforeMinutes,_that.hdmiInputId,_that.tvControl,_that.station,_that.packages,_that.products,_that.tvBackground,_that.serverTime,_that.serverUtcOffsetMinutes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeviceState implements DeviceState {
  const _DeviceState({this.deviceId = '', this.deviceName = '', this.paired = false, this.pairCode, this.businessName = '', this.idleMessage = '', this.warnBeforeMinutes = 5, this.hdmiInputId = '', this.tvControl = const TvControl(), this.station,  List<RentalPackage> packages = const <RentalPackage>[],  List<Product> products = const <Product>[], this.tvBackground = const TvBackground(), required this.serverTime, @JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false) this.serverUtcOffsetMinutes}): _packages = packages,_products = products;
  factory _DeviceState.fromJson(Map<String, dynamic> json) => _$DeviceStateFromJson(json);

@override@JsonKey() final  String deviceId;
@override@JsonKey() final  String deviceName;
@override@JsonKey() final  bool paired;
@override final  String? pairCode;
@override@JsonKey() final  String businessName;
@override@JsonKey() final  String idleMessage;
@override@JsonKey() final  int warnBeforeMinutes;
/// Input HDMI pilihan kasir untuk "Mulai Main"; kosong = HDMI pertama.
@override@JsonKey() final  String hdmiInputId;
/// Cara memindahkan TV bila aplikasi ini berjalan di STB / TV box.
@override@JsonKey() final  TvControl tvControl;
@override final  Station? station;
 final  List<RentalPackage> _packages;
@override@JsonKey() List<RentalPackage> get packages {
  if (_packages is EqualUnmodifiableListView) return _packages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_packages);
}

 final  List<Product> _products;
@override@JsonKey() List<Product> get products {
  if (_products is EqualUnmodifiableListView) return _products;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_products);
}

/// Background layar pilihan rental.
@override@JsonKey() final  TvBackground tvBackground;
@override final  DateTime serverTime;
/// Zona waktu server (menit dari UTC), dibaca dari string `server_time`.
/// Dipakai agar jam di layar mengikuti jam kasir, bukan zona waktu TV.
@override@JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false) final  int? serverUtcOffsetMinutes;

/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceStateCopyWith<_DeviceState> get copyWith => __$DeviceStateCopyWithImpl<_DeviceState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceState&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.deviceName, deviceName) || other.deviceName == deviceName)&&(identical(other.paired, paired) || other.paired == paired)&&(identical(other.pairCode, pairCode) || other.pairCode == pairCode)&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.idleMessage, idleMessage) || other.idleMessage == idleMessage)&&(identical(other.warnBeforeMinutes, warnBeforeMinutes) || other.warnBeforeMinutes == warnBeforeMinutes)&&(identical(other.hdmiInputId, hdmiInputId) || other.hdmiInputId == hdmiInputId)&&(identical(other.tvControl, tvControl) || other.tvControl == tvControl)&&(identical(other.station, station) || other.station == station)&&const DeepCollectionEquality().equals(other.packages, _packages)&&const DeepCollectionEquality().equals(other.products, _products)&&(identical(other.tvBackground, tvBackground) || other.tvBackground == tvBackground)&&(identical(other.serverTime, serverTime) || other.serverTime == serverTime)&&(identical(other.serverUtcOffsetMinutes, serverUtcOffsetMinutes) || other.serverUtcOffsetMinutes == serverUtcOffsetMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deviceId,deviceName,paired,pairCode,businessName,idleMessage,warnBeforeMinutes,hdmiInputId,tvControl,station,const DeepCollectionEquality().hash(_packages),const DeepCollectionEquality().hash(_products),tvBackground,serverTime,serverUtcOffsetMinutes);
}

@override
String toString() {
    return 'DeviceState(deviceId: $deviceId, deviceName: $deviceName, paired: $paired, pairCode: $pairCode, businessName: $businessName, idleMessage: $idleMessage, warnBeforeMinutes: $warnBeforeMinutes, hdmiInputId: $hdmiInputId, tvControl: $tvControl, station: $station, packages: $packages, products: $products, tvBackground: $tvBackground, serverTime: $serverTime, serverUtcOffsetMinutes: $serverUtcOffsetMinutes)';
}


}

/// @nodoc
abstract mixin class _$DeviceStateCopyWith<$Res> implements $DeviceStateCopyWith<$Res> {
  factory _$DeviceStateCopyWith(_DeviceState value, $Res Function(_DeviceState) _then) = __$DeviceStateCopyWithImpl;
@override @useResult
$Res call({
 String deviceId, String deviceName, bool paired, String? pairCode, String businessName, String idleMessage, int warnBeforeMinutes, String hdmiInputId, TvControl tvControl, Station? station, List<RentalPackage> packages, List<Product> products, TvBackground tvBackground, DateTime serverTime,@JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false) int? serverUtcOffsetMinutes
});


@override $TvControlCopyWith<$Res> get tvControl;@override $StationCopyWith<$Res>? get station;@override $TvBackgroundCopyWith<$Res> get tvBackground;

}
/// @nodoc
class __$DeviceStateCopyWithImpl<$Res>
    implements _$DeviceStateCopyWith<$Res> {
  __$DeviceStateCopyWithImpl(this._self, this._then);

  final _DeviceState _self;
  final $Res Function(_DeviceState) _then;

/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deviceId = null,Object? deviceName = null,Object? paired = null,Object? pairCode = freezed,Object? businessName = null,Object? idleMessage = null,Object? warnBeforeMinutes = null,Object? hdmiInputId = null,Object? tvControl = null,Object? station = freezed,Object? packages = null,Object? products = null,Object? tvBackground = null,Object? serverTime = null,Object? serverUtcOffsetMinutes = freezed,}) {
  return _then(_DeviceState(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,deviceName: null == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String,paired: null == paired ? _self.paired : paired // ignore: cast_nullable_to_non_nullable
as bool,pairCode: freezed == pairCode ? _self.pairCode : pairCode // ignore: cast_nullable_to_non_nullable
as String?,businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,idleMessage: null == idleMessage ? _self.idleMessage : idleMessage // ignore: cast_nullable_to_non_nullable
as String,warnBeforeMinutes: null == warnBeforeMinutes ? _self.warnBeforeMinutes : warnBeforeMinutes // ignore: cast_nullable_to_non_nullable
as int,hdmiInputId: null == hdmiInputId ? _self.hdmiInputId : hdmiInputId // ignore: cast_nullable_to_non_nullable
as String,tvControl: null == tvControl ? _self.tvControl : tvControl // ignore: cast_nullable_to_non_nullable
as TvControl,station: freezed == station ? _self.station : station // ignore: cast_nullable_to_non_nullable
as Station?,packages: null == packages ? _self._packages : packages // ignore: cast_nullable_to_non_nullable
as List<RentalPackage>,products: null == products ? _self._products : products // ignore: cast_nullable_to_non_nullable
as List<Product>,tvBackground: null == tvBackground ? _self.tvBackground : tvBackground // ignore: cast_nullable_to_non_nullable
as TvBackground,serverTime: null == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime,serverUtcOffsetMinutes: freezed == serverUtcOffsetMinutes ? _self.serverUtcOffsetMinutes : serverUtcOffsetMinutes // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TvControlCopyWith<$Res> get tvControl {
  
  return $TvControlCopyWith<$Res>(_self.tvControl, (value) {
    return _then(_self.copyWith(tvControl: value));
  });
}/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StationCopyWith<$Res>? get station {
    if (_self.station == null) {
    return null;
  }

  return $StationCopyWith<$Res>(_self.station!, (value) {
    return _then(_self.copyWith(station: value));
  });
}/// Create a copy of DeviceState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TvBackgroundCopyWith<$Res> get tvBackground {
  
  return $TvBackgroundCopyWith<$Res>(_self.tvBackground, (value) {
    return _then(_self.copyWith(tvBackground: value));
  });
}
}


/// @nodoc
mixin _$TvBackground {

/// '' = animasi bawaan, id gambar bawaan (`assets/backgrounds/<id>.jpg`),
/// atau [TvBackground.custom] = gambar upload rental.
 String get id;/// Persen lapisan gelap di atas gambar (0–80).
 int get dim;/// Versi gambar upload; berubah setiap gambarnya diganti.
 int get imageVersion;
/// Create a copy of TvBackground
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TvBackgroundCopyWith<TvBackground> get copyWith => _$TvBackgroundCopyWithImpl<TvBackground>(this as TvBackground, _$identity);

  /// Serializes this TvBackground to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TvBackground;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TvBackground&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.dim, _this.dim) || other.dim == _this.dim)&&(identical(other.imageVersion, _this.imageVersion) || other.imageVersion == _this.imageVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TvBackground;
  return Object.hash(runtimeType,_this.id,_this.dim,_this.imageVersion);
}

@override
String toString() {
  final _this = this as TvBackground;
  return 'TvBackground(id: ${_this.id}, dim: ${_this.dim}, imageVersion: ${_this.imageVersion})';
}


}

/// @nodoc
abstract mixin class $TvBackgroundCopyWith<$Res>  {
  factory $TvBackgroundCopyWith(TvBackground value, $Res Function(TvBackground) _then) = _$TvBackgroundCopyWithImpl;
@useResult
$Res call({
 String id, int dim, int imageVersion
});




}
/// @nodoc
class _$TvBackgroundCopyWithImpl<$Res>
    implements $TvBackgroundCopyWith<$Res> {
  _$TvBackgroundCopyWithImpl(this._self, this._then);

  final TvBackground _self;
  final $Res Function(TvBackground) _then;

/// Create a copy of TvBackground
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? dim = null,Object? imageVersion = null,}) {
  return _then(TvBackground(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,dim: null == dim ? _self.dim : dim // ignore: cast_nullable_to_non_nullable
as int,imageVersion: null == imageVersion ? _self.imageVersion : imageVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TvBackground].
extension TvBackgroundPatterns on TvBackground {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TvBackground value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TvBackground() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TvBackground value)  $default,){
final _that = this;
switch (_that) {
case _TvBackground():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TvBackground value)?  $default,){
final _that = this;
switch (_that) {
case _TvBackground() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int dim,  int imageVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TvBackground() when $default != null:
return $default(_that.id,_that.dim,_that.imageVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int dim,  int imageVersion)  $default,) {final _that = this;
switch (_that) {
case _TvBackground():
return $default(_that.id,_that.dim,_that.imageVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int dim,  int imageVersion)?  $default,) {final _that = this;
switch (_that) {
case _TvBackground() when $default != null:
return $default(_that.id,_that.dim,_that.imageVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TvBackground extends TvBackground {
  const _TvBackground({this.id = '', this.dim = 35, this.imageVersion = 0}): super._();
  factory _TvBackground.fromJson(Map<String, dynamic> json) => _$TvBackgroundFromJson(json);

/// '' = animasi bawaan, id gambar bawaan (`assets/backgrounds/<id>.jpg`),
/// atau [TvBackground.custom] = gambar upload rental.
@override@JsonKey() final  String id;
/// Persen lapisan gelap di atas gambar (0–80).
@override@JsonKey() final  int dim;
/// Versi gambar upload; berubah setiap gambarnya diganti.
@override@JsonKey() final  int imageVersion;

/// Create a copy of TvBackground
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TvBackgroundCopyWith<_TvBackground> get copyWith => __$TvBackgroundCopyWithImpl<_TvBackground>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TvBackgroundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TvBackground&&(identical(other.id, id) || other.id == id)&&(identical(other.dim, dim) || other.dim == dim)&&(identical(other.imageVersion, imageVersion) || other.imageVersion == imageVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,dim,imageVersion);
}

@override
String toString() {
    return 'TvBackground(id: $id, dim: $dim, imageVersion: $imageVersion)';
}


}

/// @nodoc
abstract mixin class _$TvBackgroundCopyWith<$Res> implements $TvBackgroundCopyWith<$Res> {
  factory _$TvBackgroundCopyWith(_TvBackground value, $Res Function(_TvBackground) _then) = __$TvBackgroundCopyWithImpl;
@override @useResult
$Res call({
 String id, int dim, int imageVersion
});




}
/// @nodoc
class __$TvBackgroundCopyWithImpl<$Res>
    implements _$TvBackgroundCopyWith<$Res> {
  __$TvBackgroundCopyWithImpl(this._self, this._then);

  final _TvBackground _self;
  final $Res Function(_TvBackground) _then;

/// Create a copy of TvBackground
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? dim = null,Object? imageVersion = null,}) {
  return _then(_TvBackground(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,dim: null == dim ? _self.dim : dim // ignore: cast_nullable_to_non_nullable
as int,imageVersion: null == imageVersion ? _self.imageVersion : imageVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$Station {

 String get id; String get code; String get name; String get consoleType; String get ratePlanName;/// Harga yang berlaku sekarang (setelah happy hour / tarif malam).
 int get pricePerHour; int get basePricePerHour; String get activeRateName; BookingBrief? get nextBooking; String get status; String get note; DeviceBrief? get device; Session? get session; DateTime? get serverTime;
/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StationCopyWith<Station> get copyWith => _$StationCopyWithImpl<Station>(this as Station, _$identity);

  /// Serializes this Station to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Station;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Station&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.consoleType, _this.consoleType) || other.consoleType == _this.consoleType)&&(identical(other.ratePlanName, _this.ratePlanName) || other.ratePlanName == _this.ratePlanName)&&(identical(other.pricePerHour, _this.pricePerHour) || other.pricePerHour == _this.pricePerHour)&&(identical(other.basePricePerHour, _this.basePricePerHour) || other.basePricePerHour == _this.basePricePerHour)&&(identical(other.activeRateName, _this.activeRateName) || other.activeRateName == _this.activeRateName)&&(identical(other.nextBooking, _this.nextBooking) || other.nextBooking == _this.nextBooking)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.device, _this.device) || other.device == _this.device)&&(identical(other.session, _this.session) || other.session == _this.session)&&(identical(other.serverTime, _this.serverTime) || other.serverTime == _this.serverTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Station;
  return Object.hash(runtimeType,_this.id,_this.code,_this.name,_this.consoleType,_this.ratePlanName,_this.pricePerHour,_this.basePricePerHour,_this.activeRateName,_this.nextBooking,_this.status,_this.note,_this.device,_this.session,_this.serverTime);
}

@override
String toString() {
  final _this = this as Station;
  return 'Station(id: ${_this.id}, code: ${_this.code}, name: ${_this.name}, consoleType: ${_this.consoleType}, ratePlanName: ${_this.ratePlanName}, pricePerHour: ${_this.pricePerHour}, basePricePerHour: ${_this.basePricePerHour}, activeRateName: ${_this.activeRateName}, nextBooking: ${_this.nextBooking}, status: ${_this.status}, note: ${_this.note}, device: ${_this.device}, session: ${_this.session}, serverTime: ${_this.serverTime})';
}


}

/// @nodoc
abstract mixin class $StationCopyWith<$Res>  {
  factory $StationCopyWith(Station value, $Res Function(Station) _then) = _$StationCopyWithImpl;
@useResult
$Res call({
 String id, String code, String name, String consoleType, String ratePlanName, int pricePerHour, int basePricePerHour, String activeRateName, BookingBrief? nextBooking, String status, String note, DeviceBrief? device, Session? session, DateTime? serverTime
});


$BookingBriefCopyWith<$Res>? get nextBooking;$DeviceBriefCopyWith<$Res>? get device;$SessionCopyWith<$Res>? get session;

}
/// @nodoc
class _$StationCopyWithImpl<$Res>
    implements $StationCopyWith<$Res> {
  _$StationCopyWithImpl(this._self, this._then);

  final Station _self;
  final $Res Function(Station) _then;

/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? code = null,Object? name = null,Object? consoleType = null,Object? ratePlanName = null,Object? pricePerHour = null,Object? basePricePerHour = null,Object? activeRateName = null,Object? nextBooking = freezed,Object? status = null,Object? note = null,Object? device = freezed,Object? session = freezed,Object? serverTime = freezed,}) {
  return _then(Station(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,consoleType: null == consoleType ? _self.consoleType : consoleType // ignore: cast_nullable_to_non_nullable
as String,ratePlanName: null == ratePlanName ? _self.ratePlanName : ratePlanName // ignore: cast_nullable_to_non_nullable
as String,pricePerHour: null == pricePerHour ? _self.pricePerHour : pricePerHour // ignore: cast_nullable_to_non_nullable
as int,basePricePerHour: null == basePricePerHour ? _self.basePricePerHour : basePricePerHour // ignore: cast_nullable_to_non_nullable
as int,activeRateName: null == activeRateName ? _self.activeRateName : activeRateName // ignore: cast_nullable_to_non_nullable
as String,nextBooking: freezed == nextBooking ? _self.nextBooking : nextBooking // ignore: cast_nullable_to_non_nullable
as BookingBrief?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceBrief?,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session?,serverTime: freezed == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingBriefCopyWith<$Res>? get nextBooking {
    if (_self.nextBooking == null) {
    return null;
  }

  return $BookingBriefCopyWith<$Res>(_self.nextBooking!, (value) {
    return _then(_self.copyWith(nextBooking: value));
  });
}/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeviceBriefCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $DeviceBriefCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res>? get session {
    if (_self.session == null) {
    return null;
  }

  return $SessionCopyWith<$Res>(_self.session!, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}


/// Adds pattern-matching-related methods to [Station].
extension StationPatterns on Station {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Station value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Station() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Station value)  $default,){
final _that = this;
switch (_that) {
case _Station():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Station value)?  $default,){
final _that = this;
switch (_that) {
case _Station() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String code,  String name,  String consoleType,  String ratePlanName,  int pricePerHour,  int basePricePerHour,  String activeRateName,  BookingBrief? nextBooking,  String status,  String note,  DeviceBrief? device,  Session? session,  DateTime? serverTime)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Station() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.consoleType,_that.ratePlanName,_that.pricePerHour,_that.basePricePerHour,_that.activeRateName,_that.nextBooking,_that.status,_that.note,_that.device,_that.session,_that.serverTime);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String code,  String name,  String consoleType,  String ratePlanName,  int pricePerHour,  int basePricePerHour,  String activeRateName,  BookingBrief? nextBooking,  String status,  String note,  DeviceBrief? device,  Session? session,  DateTime? serverTime)  $default,) {final _that = this;
switch (_that) {
case _Station():
return $default(_that.id,_that.code,_that.name,_that.consoleType,_that.ratePlanName,_that.pricePerHour,_that.basePricePerHour,_that.activeRateName,_that.nextBooking,_that.status,_that.note,_that.device,_that.session,_that.serverTime);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String code,  String name,  String consoleType,  String ratePlanName,  int pricePerHour,  int basePricePerHour,  String activeRateName,  BookingBrief? nextBooking,  String status,  String note,  DeviceBrief? device,  Session? session,  DateTime? serverTime)?  $default,) {final _that = this;
switch (_that) {
case _Station() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.consoleType,_that.ratePlanName,_that.pricePerHour,_that.basePricePerHour,_that.activeRateName,_that.nextBooking,_that.status,_that.note,_that.device,_that.session,_that.serverTime);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Station implements Station {
  const _Station({this.id = '', this.code = '', this.name = '', this.consoleType = '', this.ratePlanName = '', this.pricePerHour = 0, this.basePricePerHour = 0, this.activeRateName = '', this.nextBooking, this.status = StationStatus.idle, this.note = '', this.device, this.session, this.serverTime});
  factory _Station.fromJson(Map<String, dynamic> json) => _$StationFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String code;
@override@JsonKey() final  String name;
@override@JsonKey() final  String consoleType;
@override@JsonKey() final  String ratePlanName;
/// Harga yang berlaku sekarang (setelah happy hour / tarif malam).
@override@JsonKey() final  int pricePerHour;
@override@JsonKey() final  int basePricePerHour;
@override@JsonKey() final  String activeRateName;
@override final  BookingBrief? nextBooking;
@override@JsonKey() final  String status;
@override@JsonKey() final  String note;
@override final  DeviceBrief? device;
@override final  Session? session;
@override final  DateTime? serverTime;

/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StationCopyWith<_Station> get copyWith => __$StationCopyWithImpl<_Station>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Station&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.consoleType, consoleType) || other.consoleType == consoleType)&&(identical(other.ratePlanName, ratePlanName) || other.ratePlanName == ratePlanName)&&(identical(other.pricePerHour, pricePerHour) || other.pricePerHour == pricePerHour)&&(identical(other.basePricePerHour, basePricePerHour) || other.basePricePerHour == basePricePerHour)&&(identical(other.activeRateName, activeRateName) || other.activeRateName == activeRateName)&&(identical(other.nextBooking, nextBooking) || other.nextBooking == nextBooking)&&(identical(other.status, status) || other.status == status)&&(identical(other.note, note) || other.note == note)&&(identical(other.device, device) || other.device == device)&&(identical(other.session, session) || other.session == session)&&(identical(other.serverTime, serverTime) || other.serverTime == serverTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,code,name,consoleType,ratePlanName,pricePerHour,basePricePerHour,activeRateName,nextBooking,status,note,device,session,serverTime);
}

@override
String toString() {
    return 'Station(id: $id, code: $code, name: $name, consoleType: $consoleType, ratePlanName: $ratePlanName, pricePerHour: $pricePerHour, basePricePerHour: $basePricePerHour, activeRateName: $activeRateName, nextBooking: $nextBooking, status: $status, note: $note, device: $device, session: $session, serverTime: $serverTime)';
}


}

/// @nodoc
abstract mixin class _$StationCopyWith<$Res> implements $StationCopyWith<$Res> {
  factory _$StationCopyWith(_Station value, $Res Function(_Station) _then) = __$StationCopyWithImpl;
@override @useResult
$Res call({
 String id, String code, String name, String consoleType, String ratePlanName, int pricePerHour, int basePricePerHour, String activeRateName, BookingBrief? nextBooking, String status, String note, DeviceBrief? device, Session? session, DateTime? serverTime
});


@override $BookingBriefCopyWith<$Res>? get nextBooking;@override $DeviceBriefCopyWith<$Res>? get device;@override $SessionCopyWith<$Res>? get session;

}
/// @nodoc
class __$StationCopyWithImpl<$Res>
    implements _$StationCopyWith<$Res> {
  __$StationCopyWithImpl(this._self, this._then);

  final _Station _self;
  final $Res Function(_Station) _then;

/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? code = null,Object? name = null,Object? consoleType = null,Object? ratePlanName = null,Object? pricePerHour = null,Object? basePricePerHour = null,Object? activeRateName = null,Object? nextBooking = freezed,Object? status = null,Object? note = null,Object? device = freezed,Object? session = freezed,Object? serverTime = freezed,}) {
  return _then(_Station(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,consoleType: null == consoleType ? _self.consoleType : consoleType // ignore: cast_nullable_to_non_nullable
as String,ratePlanName: null == ratePlanName ? _self.ratePlanName : ratePlanName // ignore: cast_nullable_to_non_nullable
as String,pricePerHour: null == pricePerHour ? _self.pricePerHour : pricePerHour // ignore: cast_nullable_to_non_nullable
as int,basePricePerHour: null == basePricePerHour ? _self.basePricePerHour : basePricePerHour // ignore: cast_nullable_to_non_nullable
as int,activeRateName: null == activeRateName ? _self.activeRateName : activeRateName // ignore: cast_nullable_to_non_nullable
as String,nextBooking: freezed == nextBooking ? _self.nextBooking : nextBooking // ignore: cast_nullable_to_non_nullable
as BookingBrief?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as DeviceBrief?,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session?,serverTime: freezed == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingBriefCopyWith<$Res>? get nextBooking {
    if (_self.nextBooking == null) {
    return null;
  }

  return $BookingBriefCopyWith<$Res>(_self.nextBooking!, (value) {
    return _then(_self.copyWith(nextBooking: value));
  });
}/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeviceBriefCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $DeviceBriefCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}/// Create a copy of Station
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res>? get session {
    if (_self.session == null) {
    return null;
  }

  return $SessionCopyWith<$Res>(_self.session!, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}


/// @nodoc
mixin _$BookingBrief {

 String get customerName; DateTime get startAt; DateTime get endAt;
/// Create a copy of BookingBrief
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingBriefCopyWith<BookingBrief> get copyWith => _$BookingBriefCopyWithImpl<BookingBrief>(this as BookingBrief, _$identity);

  /// Serializes this BookingBrief to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingBrief;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingBrief&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.startAt, _this.startAt) || other.startAt == _this.startAt)&&(identical(other.endAt, _this.endAt) || other.endAt == _this.endAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingBrief;
  return Object.hash(runtimeType,_this.customerName,_this.startAt,_this.endAt);
}

@override
String toString() {
  final _this = this as BookingBrief;
  return 'BookingBrief(customerName: ${_this.customerName}, startAt: ${_this.startAt}, endAt: ${_this.endAt})';
}


}

/// @nodoc
abstract mixin class $BookingBriefCopyWith<$Res>  {
  factory $BookingBriefCopyWith(BookingBrief value, $Res Function(BookingBrief) _then) = _$BookingBriefCopyWithImpl;
@useResult
$Res call({
 String customerName, DateTime startAt, DateTime endAt
});




}
/// @nodoc
class _$BookingBriefCopyWithImpl<$Res>
    implements $BookingBriefCopyWith<$Res> {
  _$BookingBriefCopyWithImpl(this._self, this._then);

  final BookingBrief _self;
  final $Res Function(BookingBrief) _then;

/// Create a copy of BookingBrief
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? customerName = null,Object? startAt = null,Object? endAt = null,}) {
  return _then(BookingBrief(
customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,startAt: null == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime,endAt: null == endAt ? _self.endAt : endAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingBrief].
extension BookingBriefPatterns on BookingBrief {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingBrief value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingBrief() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingBrief value)  $default,){
final _that = this;
switch (_that) {
case _BookingBrief():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingBrief value)?  $default,){
final _that = this;
switch (_that) {
case _BookingBrief() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String customerName,  DateTime startAt,  DateTime endAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingBrief() when $default != null:
return $default(_that.customerName,_that.startAt,_that.endAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String customerName,  DateTime startAt,  DateTime endAt)  $default,) {final _that = this;
switch (_that) {
case _BookingBrief():
return $default(_that.customerName,_that.startAt,_that.endAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String customerName,  DateTime startAt,  DateTime endAt)?  $default,) {final _that = this;
switch (_that) {
case _BookingBrief() when $default != null:
return $default(_that.customerName,_that.startAt,_that.endAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingBrief implements BookingBrief {
  const _BookingBrief({this.customerName = '', required this.startAt, required this.endAt});
  factory _BookingBrief.fromJson(Map<String, dynamic> json) => _$BookingBriefFromJson(json);

@override@JsonKey() final  String customerName;
@override final  DateTime startAt;
@override final  DateTime endAt;

/// Create a copy of BookingBrief
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingBriefCopyWith<_BookingBrief> get copyWith => __$BookingBriefCopyWithImpl<_BookingBrief>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingBriefToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingBrief&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.startAt, startAt) || other.startAt == startAt)&&(identical(other.endAt, endAt) || other.endAt == endAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,customerName,startAt,endAt);
}

@override
String toString() {
    return 'BookingBrief(customerName: $customerName, startAt: $startAt, endAt: $endAt)';
}


}

/// @nodoc
abstract mixin class _$BookingBriefCopyWith<$Res> implements $BookingBriefCopyWith<$Res> {
  factory _$BookingBriefCopyWith(_BookingBrief value, $Res Function(_BookingBrief) _then) = __$BookingBriefCopyWithImpl;
@override @useResult
$Res call({
 String customerName, DateTime startAt, DateTime endAt
});




}
/// @nodoc
class __$BookingBriefCopyWithImpl<$Res>
    implements _$BookingBriefCopyWith<$Res> {
  __$BookingBriefCopyWithImpl(this._self, this._then);

  final _BookingBrief _self;
  final $Res Function(_BookingBrief) _then;

/// Create a copy of BookingBrief
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? customerName = null,Object? startAt = null,Object? endAt = null,}) {
  return _then(_BookingBrief(
customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,startAt: null == startAt ? _self.startAt : startAt // ignore: cast_nullable_to_non_nullable
as DateTime,endAt: null == endAt ? _self.endAt : endAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$DeviceBrief {

 String get id; String get name; bool get online;
/// Create a copy of DeviceBrief
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceBriefCopyWith<DeviceBrief> get copyWith => _$DeviceBriefCopyWithImpl<DeviceBrief>(this as DeviceBrief, _$identity);

  /// Serializes this DeviceBrief to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceBrief;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceBrief&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.online, _this.online) || other.online == _this.online));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceBrief;
  return Object.hash(runtimeType,_this.id,_this.name,_this.online);
}

@override
String toString() {
  final _this = this as DeviceBrief;
  return 'DeviceBrief(id: ${_this.id}, name: ${_this.name}, online: ${_this.online})';
}


}

/// @nodoc
abstract mixin class $DeviceBriefCopyWith<$Res>  {
  factory $DeviceBriefCopyWith(DeviceBrief value, $Res Function(DeviceBrief) _then) = _$DeviceBriefCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool online
});




}
/// @nodoc
class _$DeviceBriefCopyWithImpl<$Res>
    implements $DeviceBriefCopyWith<$Res> {
  _$DeviceBriefCopyWithImpl(this._self, this._then);

  final DeviceBrief _self;
  final $Res Function(DeviceBrief) _then;

/// Create a copy of DeviceBrief
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? online = null,}) {
  return _then(DeviceBrief(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [DeviceBrief].
extension DeviceBriefPatterns on DeviceBrief {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceBrief value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceBrief() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceBrief value)  $default,){
final _that = this;
switch (_that) {
case _DeviceBrief():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceBrief value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceBrief() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool online)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceBrief() when $default != null:
return $default(_that.id,_that.name,_that.online);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool online)  $default,) {final _that = this;
switch (_that) {
case _DeviceBrief():
return $default(_that.id,_that.name,_that.online);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool online)?  $default,) {final _that = this;
switch (_that) {
case _DeviceBrief() when $default != null:
return $default(_that.id,_that.name,_that.online);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeviceBrief implements DeviceBrief {
  const _DeviceBrief({this.id = '', this.name = '', this.online = false});
  factory _DeviceBrief.fromJson(Map<String, dynamic> json) => _$DeviceBriefFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String name;
@override@JsonKey() final  bool online;

/// Create a copy of DeviceBrief
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceBriefCopyWith<_DeviceBrief> get copyWith => __$DeviceBriefCopyWithImpl<_DeviceBrief>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceBriefToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceBrief&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.online, online) || other.online == online));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,online);
}

@override
String toString() {
    return 'DeviceBrief(id: $id, name: $name, online: $online)';
}


}

/// @nodoc
abstract mixin class _$DeviceBriefCopyWith<$Res> implements $DeviceBriefCopyWith<$Res> {
  factory _$DeviceBriefCopyWith(_DeviceBrief value, $Res Function(_DeviceBrief) _then) = __$DeviceBriefCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool online
});




}
/// @nodoc
class __$DeviceBriefCopyWithImpl<$Res>
    implements _$DeviceBriefCopyWith<$Res> {
  __$DeviceBriefCopyWithImpl(this._self, this._then);

  final _DeviceBrief _self;
  final $Res Function(_DeviceBrief) _then;

/// Create a copy of DeviceBrief
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? online = null,}) {
  return _then(_DeviceBrief(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Session {

 String get id; String get number; String get billingMode; String get status; String get customerName; String get packageName; int get pricePerHour; int get currentPricePerHour; String get activeRateName; int get minMinutes; int get roundingMinutes; int get bookedMinutes; DateTime get startedAt; DateTime? get endsAt; DateTime? get endedAt; DateTime? get pausedAt; int get playedSeconds; int? get remainingSeconds; int get rentalAmount; int get fnbAmount; int get totalAmount;/// Dibayar di muka di kasir; [amountDue] = kekurangan yang belum dibayar.
 bool get prepaid; int? get amountDue; String get note; List<SessionOrder> get orders; DateTime get serverTime;
/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionCopyWith<Session> get copyWith => _$SessionCopyWithImpl<Session>(this as Session, _$identity);

  /// Serializes this Session to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Session;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Session&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.number, _this.number) || other.number == _this.number)&&(identical(other.billingMode, _this.billingMode) || other.billingMode == _this.billingMode)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.packageName, _this.packageName) || other.packageName == _this.packageName)&&(identical(other.pricePerHour, _this.pricePerHour) || other.pricePerHour == _this.pricePerHour)&&(identical(other.currentPricePerHour, _this.currentPricePerHour) || other.currentPricePerHour == _this.currentPricePerHour)&&(identical(other.activeRateName, _this.activeRateName) || other.activeRateName == _this.activeRateName)&&(identical(other.minMinutes, _this.minMinutes) || other.minMinutes == _this.minMinutes)&&(identical(other.roundingMinutes, _this.roundingMinutes) || other.roundingMinutes == _this.roundingMinutes)&&(identical(other.bookedMinutes, _this.bookedMinutes) || other.bookedMinutes == _this.bookedMinutes)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.endedAt, _this.endedAt) || other.endedAt == _this.endedAt)&&(identical(other.pausedAt, _this.pausedAt) || other.pausedAt == _this.pausedAt)&&(identical(other.playedSeconds, _this.playedSeconds) || other.playedSeconds == _this.playedSeconds)&&(identical(other.remainingSeconds, _this.remainingSeconds) || other.remainingSeconds == _this.remainingSeconds)&&(identical(other.rentalAmount, _this.rentalAmount) || other.rentalAmount == _this.rentalAmount)&&(identical(other.fnbAmount, _this.fnbAmount) || other.fnbAmount == _this.fnbAmount)&&(identical(other.totalAmount, _this.totalAmount) || other.totalAmount == _this.totalAmount)&&(identical(other.prepaid, _this.prepaid) || other.prepaid == _this.prepaid)&&(identical(other.amountDue, _this.amountDue) || other.amountDue == _this.amountDue)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.orders, _this.orders)&&(identical(other.serverTime, _this.serverTime) || other.serverTime == _this.serverTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Session;
  return Object.hashAll([runtimeType,_this.id,_this.number,_this.billingMode,_this.status,_this.customerName,_this.packageName,_this.pricePerHour,_this.currentPricePerHour,_this.activeRateName,_this.minMinutes,_this.roundingMinutes,_this.bookedMinutes,_this.startedAt,_this.endsAt,_this.endedAt,_this.pausedAt,_this.playedSeconds,_this.remainingSeconds,_this.rentalAmount,_this.fnbAmount,_this.totalAmount,_this.prepaid,_this.amountDue,_this.note,const DeepCollectionEquality().hash(_this.orders),_this.serverTime]);
}

@override
String toString() {
  final _this = this as Session;
  return 'Session(id: ${_this.id}, number: ${_this.number}, billingMode: ${_this.billingMode}, status: ${_this.status}, customerName: ${_this.customerName}, packageName: ${_this.packageName}, pricePerHour: ${_this.pricePerHour}, currentPricePerHour: ${_this.currentPricePerHour}, activeRateName: ${_this.activeRateName}, minMinutes: ${_this.minMinutes}, roundingMinutes: ${_this.roundingMinutes}, bookedMinutes: ${_this.bookedMinutes}, startedAt: ${_this.startedAt}, endsAt: ${_this.endsAt}, endedAt: ${_this.endedAt}, pausedAt: ${_this.pausedAt}, playedSeconds: ${_this.playedSeconds}, remainingSeconds: ${_this.remainingSeconds}, rentalAmount: ${_this.rentalAmount}, fnbAmount: ${_this.fnbAmount}, totalAmount: ${_this.totalAmount}, prepaid: ${_this.prepaid}, amountDue: ${_this.amountDue}, note: ${_this.note}, orders: ${_this.orders}, serverTime: ${_this.serverTime})';
}


}

/// @nodoc
abstract mixin class $SessionCopyWith<$Res>  {
  factory $SessionCopyWith(Session value, $Res Function(Session) _then) = _$SessionCopyWithImpl;
@useResult
$Res call({
 String id, String number, String billingMode, String status, String customerName, String packageName, int pricePerHour, int currentPricePerHour, String activeRateName, int minMinutes, int roundingMinutes, int bookedMinutes, DateTime startedAt, DateTime? endsAt, DateTime? endedAt, DateTime? pausedAt, int playedSeconds, int? remainingSeconds, int rentalAmount, int fnbAmount, int totalAmount, bool prepaid, int? amountDue, String note, List<SessionOrder> orders, DateTime serverTime
});




}
/// @nodoc
class _$SessionCopyWithImpl<$Res>
    implements $SessionCopyWith<$Res> {
  _$SessionCopyWithImpl(this._self, this._then);

  final Session _self;
  final $Res Function(Session) _then;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? number = null,Object? billingMode = null,Object? status = null,Object? customerName = null,Object? packageName = null,Object? pricePerHour = null,Object? currentPricePerHour = null,Object? activeRateName = null,Object? minMinutes = null,Object? roundingMinutes = null,Object? bookedMinutes = null,Object? startedAt = null,Object? endsAt = freezed,Object? endedAt = freezed,Object? pausedAt = freezed,Object? playedSeconds = null,Object? remainingSeconds = freezed,Object? rentalAmount = null,Object? fnbAmount = null,Object? totalAmount = null,Object? prepaid = null,Object? amountDue = freezed,Object? note = null,Object? orders = null,Object? serverTime = null,}) {
  return _then(Session(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as String,billingMode: null == billingMode ? _self.billingMode : billingMode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,packageName: null == packageName ? _self.packageName : packageName // ignore: cast_nullable_to_non_nullable
as String,pricePerHour: null == pricePerHour ? _self.pricePerHour : pricePerHour // ignore: cast_nullable_to_non_nullable
as int,currentPricePerHour: null == currentPricePerHour ? _self.currentPricePerHour : currentPricePerHour // ignore: cast_nullable_to_non_nullable
as int,activeRateName: null == activeRateName ? _self.activeRateName : activeRateName // ignore: cast_nullable_to_non_nullable
as String,minMinutes: null == minMinutes ? _self.minMinutes : minMinutes // ignore: cast_nullable_to_non_nullable
as int,roundingMinutes: null == roundingMinutes ? _self.roundingMinutes : roundingMinutes // ignore: cast_nullable_to_non_nullable
as int,bookedMinutes: null == bookedMinutes ? _self.bookedMinutes : bookedMinutes // ignore: cast_nullable_to_non_nullable
as int,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pausedAt: freezed == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,playedSeconds: null == playedSeconds ? _self.playedSeconds : playedSeconds // ignore: cast_nullable_to_non_nullable
as int,remainingSeconds: freezed == remainingSeconds ? _self.remainingSeconds : remainingSeconds // ignore: cast_nullable_to_non_nullable
as int?,rentalAmount: null == rentalAmount ? _self.rentalAmount : rentalAmount // ignore: cast_nullable_to_non_nullable
as int,fnbAmount: null == fnbAmount ? _self.fnbAmount : fnbAmount // ignore: cast_nullable_to_non_nullable
as int,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,prepaid: null == prepaid ? _self.prepaid : prepaid // ignore: cast_nullable_to_non_nullable
as bool,amountDue: freezed == amountDue ? _self.amountDue : amountDue // ignore: cast_nullable_to_non_nullable
as int?,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,orders: null == orders ? _self.orders : orders // ignore: cast_nullable_to_non_nullable
as List<SessionOrder>,serverTime: null == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [Session].
extension SessionPatterns on Session {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Session value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Session() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Session value)  $default,){
final _that = this;
switch (_that) {
case _Session():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Session value)?  $default,){
final _that = this;
switch (_that) {
case _Session() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String number,  String billingMode,  String status,  String customerName,  String packageName,  int pricePerHour,  int currentPricePerHour,  String activeRateName,  int minMinutes,  int roundingMinutes,  int bookedMinutes,  DateTime startedAt,  DateTime? endsAt,  DateTime? endedAt,  DateTime? pausedAt,  int playedSeconds,  int? remainingSeconds,  int rentalAmount,  int fnbAmount,  int totalAmount,  bool prepaid,  int? amountDue,  String note,  List<SessionOrder> orders,  DateTime serverTime)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Session() when $default != null:
return $default(_that.id,_that.number,_that.billingMode,_that.status,_that.customerName,_that.packageName,_that.pricePerHour,_that.currentPricePerHour,_that.activeRateName,_that.minMinutes,_that.roundingMinutes,_that.bookedMinutes,_that.startedAt,_that.endsAt,_that.endedAt,_that.pausedAt,_that.playedSeconds,_that.remainingSeconds,_that.rentalAmount,_that.fnbAmount,_that.totalAmount,_that.prepaid,_that.amountDue,_that.note,_that.orders,_that.serverTime);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String number,  String billingMode,  String status,  String customerName,  String packageName,  int pricePerHour,  int currentPricePerHour,  String activeRateName,  int minMinutes,  int roundingMinutes,  int bookedMinutes,  DateTime startedAt,  DateTime? endsAt,  DateTime? endedAt,  DateTime? pausedAt,  int playedSeconds,  int? remainingSeconds,  int rentalAmount,  int fnbAmount,  int totalAmount,  bool prepaid,  int? amountDue,  String note,  List<SessionOrder> orders,  DateTime serverTime)  $default,) {final _that = this;
switch (_that) {
case _Session():
return $default(_that.id,_that.number,_that.billingMode,_that.status,_that.customerName,_that.packageName,_that.pricePerHour,_that.currentPricePerHour,_that.activeRateName,_that.minMinutes,_that.roundingMinutes,_that.bookedMinutes,_that.startedAt,_that.endsAt,_that.endedAt,_that.pausedAt,_that.playedSeconds,_that.remainingSeconds,_that.rentalAmount,_that.fnbAmount,_that.totalAmount,_that.prepaid,_that.amountDue,_that.note,_that.orders,_that.serverTime);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String number,  String billingMode,  String status,  String customerName,  String packageName,  int pricePerHour,  int currentPricePerHour,  String activeRateName,  int minMinutes,  int roundingMinutes,  int bookedMinutes,  DateTime startedAt,  DateTime? endsAt,  DateTime? endedAt,  DateTime? pausedAt,  int playedSeconds,  int? remainingSeconds,  int rentalAmount,  int fnbAmount,  int totalAmount,  bool prepaid,  int? amountDue,  String note,  List<SessionOrder> orders,  DateTime serverTime)?  $default,) {final _that = this;
switch (_that) {
case _Session() when $default != null:
return $default(_that.id,_that.number,_that.billingMode,_that.status,_that.customerName,_that.packageName,_that.pricePerHour,_that.currentPricePerHour,_that.activeRateName,_that.minMinutes,_that.roundingMinutes,_that.bookedMinutes,_that.startedAt,_that.endsAt,_that.endedAt,_that.pausedAt,_that.playedSeconds,_that.remainingSeconds,_that.rentalAmount,_that.fnbAmount,_that.totalAmount,_that.prepaid,_that.amountDue,_that.note,_that.orders,_that.serverTime);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Session extends Session {
  const _Session({this.id = '', this.number = '', this.billingMode = BillingMode.open, this.status = StationStatus.running, this.customerName = '', this.packageName = '', this.pricePerHour = 0, this.currentPricePerHour = 0, this.activeRateName = '', this.minMinutes = 0, this.roundingMinutes = 1, this.bookedMinutes = 0, required this.startedAt, this.endsAt, this.endedAt, this.pausedAt, this.playedSeconds = 0, this.remainingSeconds, this.rentalAmount = 0, this.fnbAmount = 0, this.totalAmount = 0, this.prepaid = false, this.amountDue, this.note = '',  List<SessionOrder> orders = const <SessionOrder>[], required this.serverTime}): _orders = orders,super._();
  factory _Session.fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String number;
@override@JsonKey() final  String billingMode;
@override@JsonKey() final  String status;
@override@JsonKey() final  String customerName;
@override@JsonKey() final  String packageName;
@override@JsonKey() final  int pricePerHour;
@override@JsonKey() final  int currentPricePerHour;
@override@JsonKey() final  String activeRateName;
@override@JsonKey() final  int minMinutes;
@override@JsonKey() final  int roundingMinutes;
@override@JsonKey() final  int bookedMinutes;
@override final  DateTime startedAt;
@override final  DateTime? endsAt;
@override final  DateTime? endedAt;
@override final  DateTime? pausedAt;
@override@JsonKey() final  int playedSeconds;
@override final  int? remainingSeconds;
@override@JsonKey() final  int rentalAmount;
@override@JsonKey() final  int fnbAmount;
@override@JsonKey() final  int totalAmount;
/// Dibayar di muka di kasir; [amountDue] = kekurangan yang belum dibayar.
@override@JsonKey() final  bool prepaid;
@override final  int? amountDue;
@override@JsonKey() final  String note;
 final  List<SessionOrder> _orders;
@override@JsonKey() List<SessionOrder> get orders {
  if (_orders is EqualUnmodifiableListView) return _orders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_orders);
}

@override final  DateTime serverTime;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionCopyWith<_Session> get copyWith => __$SessionCopyWithImpl<_Session>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Session&&(identical(other.id, id) || other.id == id)&&(identical(other.number, number) || other.number == number)&&(identical(other.billingMode, billingMode) || other.billingMode == billingMode)&&(identical(other.status, status) || other.status == status)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.packageName, packageName) || other.packageName == packageName)&&(identical(other.pricePerHour, pricePerHour) || other.pricePerHour == pricePerHour)&&(identical(other.currentPricePerHour, currentPricePerHour) || other.currentPricePerHour == currentPricePerHour)&&(identical(other.activeRateName, activeRateName) || other.activeRateName == activeRateName)&&(identical(other.minMinutes, minMinutes) || other.minMinutes == minMinutes)&&(identical(other.roundingMinutes, roundingMinutes) || other.roundingMinutes == roundingMinutes)&&(identical(other.bookedMinutes, bookedMinutes) || other.bookedMinutes == bookedMinutes)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.playedSeconds, playedSeconds) || other.playedSeconds == playedSeconds)&&(identical(other.remainingSeconds, remainingSeconds) || other.remainingSeconds == remainingSeconds)&&(identical(other.rentalAmount, rentalAmount) || other.rentalAmount == rentalAmount)&&(identical(other.fnbAmount, fnbAmount) || other.fnbAmount == fnbAmount)&&(identical(other.totalAmount, totalAmount) || other.totalAmount == totalAmount)&&(identical(other.prepaid, prepaid) || other.prepaid == prepaid)&&(identical(other.amountDue, amountDue) || other.amountDue == amountDue)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.orders, _orders)&&(identical(other.serverTime, serverTime) || other.serverTime == serverTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,number,billingMode,status,customerName,packageName,pricePerHour,currentPricePerHour,activeRateName,minMinutes,roundingMinutes,bookedMinutes,startedAt,endsAt,endedAt,pausedAt,playedSeconds,remainingSeconds,rentalAmount,fnbAmount,totalAmount,prepaid,amountDue,note,const DeepCollectionEquality().hash(_orders),serverTime]);
}

@override
String toString() {
    return 'Session(id: $id, number: $number, billingMode: $billingMode, status: $status, customerName: $customerName, packageName: $packageName, pricePerHour: $pricePerHour, currentPricePerHour: $currentPricePerHour, activeRateName: $activeRateName, minMinutes: $minMinutes, roundingMinutes: $roundingMinutes, bookedMinutes: $bookedMinutes, startedAt: $startedAt, endsAt: $endsAt, endedAt: $endedAt, pausedAt: $pausedAt, playedSeconds: $playedSeconds, remainingSeconds: $remainingSeconds, rentalAmount: $rentalAmount, fnbAmount: $fnbAmount, totalAmount: $totalAmount, prepaid: $prepaid, amountDue: $amountDue, note: $note, orders: $orders, serverTime: $serverTime)';
}


}

/// @nodoc
abstract mixin class _$SessionCopyWith<$Res> implements $SessionCopyWith<$Res> {
  factory _$SessionCopyWith(_Session value, $Res Function(_Session) _then) = __$SessionCopyWithImpl;
@override @useResult
$Res call({
 String id, String number, String billingMode, String status, String customerName, String packageName, int pricePerHour, int currentPricePerHour, String activeRateName, int minMinutes, int roundingMinutes, int bookedMinutes, DateTime startedAt, DateTime? endsAt, DateTime? endedAt, DateTime? pausedAt, int playedSeconds, int? remainingSeconds, int rentalAmount, int fnbAmount, int totalAmount, bool prepaid, int? amountDue, String note, List<SessionOrder> orders, DateTime serverTime
});




}
/// @nodoc
class __$SessionCopyWithImpl<$Res>
    implements _$SessionCopyWith<$Res> {
  __$SessionCopyWithImpl(this._self, this._then);

  final _Session _self;
  final $Res Function(_Session) _then;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? number = null,Object? billingMode = null,Object? status = null,Object? customerName = null,Object? packageName = null,Object? pricePerHour = null,Object? currentPricePerHour = null,Object? activeRateName = null,Object? minMinutes = null,Object? roundingMinutes = null,Object? bookedMinutes = null,Object? startedAt = null,Object? endsAt = freezed,Object? endedAt = freezed,Object? pausedAt = freezed,Object? playedSeconds = null,Object? remainingSeconds = freezed,Object? rentalAmount = null,Object? fnbAmount = null,Object? totalAmount = null,Object? prepaid = null,Object? amountDue = freezed,Object? note = null,Object? orders = null,Object? serverTime = null,}) {
  return _then(_Session(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as String,billingMode: null == billingMode ? _self.billingMode : billingMode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,packageName: null == packageName ? _self.packageName : packageName // ignore: cast_nullable_to_non_nullable
as String,pricePerHour: null == pricePerHour ? _self.pricePerHour : pricePerHour // ignore: cast_nullable_to_non_nullable
as int,currentPricePerHour: null == currentPricePerHour ? _self.currentPricePerHour : currentPricePerHour // ignore: cast_nullable_to_non_nullable
as int,activeRateName: null == activeRateName ? _self.activeRateName : activeRateName // ignore: cast_nullable_to_non_nullable
as String,minMinutes: null == minMinutes ? _self.minMinutes : minMinutes // ignore: cast_nullable_to_non_nullable
as int,roundingMinutes: null == roundingMinutes ? _self.roundingMinutes : roundingMinutes // ignore: cast_nullable_to_non_nullable
as int,bookedMinutes: null == bookedMinutes ? _self.bookedMinutes : bookedMinutes // ignore: cast_nullable_to_non_nullable
as int,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,pausedAt: freezed == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,playedSeconds: null == playedSeconds ? _self.playedSeconds : playedSeconds // ignore: cast_nullable_to_non_nullable
as int,remainingSeconds: freezed == remainingSeconds ? _self.remainingSeconds : remainingSeconds // ignore: cast_nullable_to_non_nullable
as int?,rentalAmount: null == rentalAmount ? _self.rentalAmount : rentalAmount // ignore: cast_nullable_to_non_nullable
as int,fnbAmount: null == fnbAmount ? _self.fnbAmount : fnbAmount // ignore: cast_nullable_to_non_nullable
as int,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,prepaid: null == prepaid ? _self.prepaid : prepaid // ignore: cast_nullable_to_non_nullable
as bool,amountDue: freezed == amountDue ? _self.amountDue : amountDue // ignore: cast_nullable_to_non_nullable
as int?,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,orders: null == orders ? _self._orders : orders // ignore: cast_nullable_to_non_nullable
as List<SessionOrder>,serverTime: null == serverTime ? _self.serverTime : serverTime // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$SessionOrder {

 String get id; String get productId; String get productName; int get price; int get qty; int get subtotal;
/// Create a copy of SessionOrder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionOrderCopyWith<SessionOrder> get copyWith => _$SessionOrderCopyWithImpl<SessionOrder>(this as SessionOrder, _$identity);

  /// Serializes this SessionOrder to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionOrder;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionOrder&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.productName, _this.productName) || other.productName == _this.productName)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.qty, _this.qty) || other.qty == _this.qty)&&(identical(other.subtotal, _this.subtotal) || other.subtotal == _this.subtotal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionOrder;
  return Object.hash(runtimeType,_this.id,_this.productId,_this.productName,_this.price,_this.qty,_this.subtotal);
}

@override
String toString() {
  final _this = this as SessionOrder;
  return 'SessionOrder(id: ${_this.id}, productId: ${_this.productId}, productName: ${_this.productName}, price: ${_this.price}, qty: ${_this.qty}, subtotal: ${_this.subtotal})';
}


}

/// @nodoc
abstract mixin class $SessionOrderCopyWith<$Res>  {
  factory $SessionOrderCopyWith(SessionOrder value, $Res Function(SessionOrder) _then) = _$SessionOrderCopyWithImpl;
@useResult
$Res call({
 String id, String productId, String productName, int price, int qty, int subtotal
});




}
/// @nodoc
class _$SessionOrderCopyWithImpl<$Res>
    implements $SessionOrderCopyWith<$Res> {
  _$SessionOrderCopyWithImpl(this._self, this._then);

  final SessionOrder _self;
  final $Res Function(SessionOrder) _then;

/// Create a copy of SessionOrder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? productId = null,Object? productName = null,Object? price = null,Object? qty = null,Object? subtotal = null,}) {
  return _then(SessionOrder(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionOrder].
extension SessionOrderPatterns on SessionOrder {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionOrder value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionOrder() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionOrder value)  $default,){
final _that = this;
switch (_that) {
case _SessionOrder():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionOrder value)?  $default,){
final _that = this;
switch (_that) {
case _SessionOrder() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String productId,  String productName,  int price,  int qty,  int subtotal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionOrder() when $default != null:
return $default(_that.id,_that.productId,_that.productName,_that.price,_that.qty,_that.subtotal);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String productId,  String productName,  int price,  int qty,  int subtotal)  $default,) {final _that = this;
switch (_that) {
case _SessionOrder():
return $default(_that.id,_that.productId,_that.productName,_that.price,_that.qty,_that.subtotal);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String productId,  String productName,  int price,  int qty,  int subtotal)?  $default,) {final _that = this;
switch (_that) {
case _SessionOrder() when $default != null:
return $default(_that.id,_that.productId,_that.productName,_that.price,_that.qty,_that.subtotal);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SessionOrder implements SessionOrder {
  const _SessionOrder({this.id = '', this.productId = '', this.productName = '', this.price = 0, this.qty = 0, this.subtotal = 0});
  factory _SessionOrder.fromJson(Map<String, dynamic> json) => _$SessionOrderFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String productId;
@override@JsonKey() final  String productName;
@override@JsonKey() final  int price;
@override@JsonKey() final  int qty;
@override@JsonKey() final  int subtotal;

/// Create a copy of SessionOrder
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionOrderCopyWith<_SessionOrder> get copyWith => __$SessionOrderCopyWithImpl<_SessionOrder>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionOrderToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionOrder&&(identical(other.id, id) || other.id == id)&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.productName, productName) || other.productName == productName)&&(identical(other.price, price) || other.price == price)&&(identical(other.qty, qty) || other.qty == qty)&&(identical(other.subtotal, subtotal) || other.subtotal == subtotal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,productId,productName,price,qty,subtotal);
}

@override
String toString() {
    return 'SessionOrder(id: $id, productId: $productId, productName: $productName, price: $price, qty: $qty, subtotal: $subtotal)';
}


}

/// @nodoc
abstract mixin class _$SessionOrderCopyWith<$Res> implements $SessionOrderCopyWith<$Res> {
  factory _$SessionOrderCopyWith(_SessionOrder value, $Res Function(_SessionOrder) _then) = __$SessionOrderCopyWithImpl;
@override @useResult
$Res call({
 String id, String productId, String productName, int price, int qty, int subtotal
});




}
/// @nodoc
class __$SessionOrderCopyWithImpl<$Res>
    implements _$SessionOrderCopyWith<$Res> {
  __$SessionOrderCopyWithImpl(this._self, this._then);

  final _SessionOrder _self;
  final $Res Function(_SessionOrder) _then;

/// Create a copy of SessionOrder
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? productId = null,Object? productName = null,Object? price = null,Object? qty = null,Object? subtotal = null,}) {
  return _then(_SessionOrder(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,subtotal: null == subtotal ? _self.subtotal : subtotal // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$RentalPackage {

 String get id; String get name; String get consoleType; int get durationMinutes; int get price; bool get isActive;
/// Create a copy of RentalPackage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RentalPackageCopyWith<RentalPackage> get copyWith => _$RentalPackageCopyWithImpl<RentalPackage>(this as RentalPackage, _$identity);

  /// Serializes this RentalPackage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RentalPackage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RentalPackage&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.consoleType, _this.consoleType) || other.consoleType == _this.consoleType)&&(identical(other.durationMinutes, _this.durationMinutes) || other.durationMinutes == _this.durationMinutes)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RentalPackage;
  return Object.hash(runtimeType,_this.id,_this.name,_this.consoleType,_this.durationMinutes,_this.price,_this.isActive);
}

@override
String toString() {
  final _this = this as RentalPackage;
  return 'RentalPackage(id: ${_this.id}, name: ${_this.name}, consoleType: ${_this.consoleType}, durationMinutes: ${_this.durationMinutes}, price: ${_this.price}, isActive: ${_this.isActive})';
}


}

/// @nodoc
abstract mixin class $RentalPackageCopyWith<$Res>  {
  factory $RentalPackageCopyWith(RentalPackage value, $Res Function(RentalPackage) _then) = _$RentalPackageCopyWithImpl;
@useResult
$Res call({
 String id, String name, String consoleType, int durationMinutes, int price, bool isActive
});




}
/// @nodoc
class _$RentalPackageCopyWithImpl<$Res>
    implements $RentalPackageCopyWith<$Res> {
  _$RentalPackageCopyWithImpl(this._self, this._then);

  final RentalPackage _self;
  final $Res Function(RentalPackage) _then;

/// Create a copy of RentalPackage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? consoleType = null,Object? durationMinutes = null,Object? price = null,Object? isActive = null,}) {
  return _then(RentalPackage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,consoleType: null == consoleType ? _self.consoleType : consoleType // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RentalPackage].
extension RentalPackagePatterns on RentalPackage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RentalPackage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RentalPackage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RentalPackage value)  $default,){
final _that = this;
switch (_that) {
case _RentalPackage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RentalPackage value)?  $default,){
final _that = this;
switch (_that) {
case _RentalPackage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String consoleType,  int durationMinutes,  int price,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RentalPackage() when $default != null:
return $default(_that.id,_that.name,_that.consoleType,_that.durationMinutes,_that.price,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String consoleType,  int durationMinutes,  int price,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _RentalPackage():
return $default(_that.id,_that.name,_that.consoleType,_that.durationMinutes,_that.price,_that.isActive);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String consoleType,  int durationMinutes,  int price,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _RentalPackage() when $default != null:
return $default(_that.id,_that.name,_that.consoleType,_that.durationMinutes,_that.price,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RentalPackage implements RentalPackage {
  const _RentalPackage({this.id = '', this.name = '', this.consoleType = '', this.durationMinutes = 0, this.price = 0, this.isActive = true});
  factory _RentalPackage.fromJson(Map<String, dynamic> json) => _$RentalPackageFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String name;
@override@JsonKey() final  String consoleType;
@override@JsonKey() final  int durationMinutes;
@override@JsonKey() final  int price;
@override@JsonKey() final  bool isActive;

/// Create a copy of RentalPackage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RentalPackageCopyWith<_RentalPackage> get copyWith => __$RentalPackageCopyWithImpl<_RentalPackage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RentalPackageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RentalPackage&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.consoleType, consoleType) || other.consoleType == consoleType)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.price, price) || other.price == price)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,consoleType,durationMinutes,price,isActive);
}

@override
String toString() {
    return 'RentalPackage(id: $id, name: $name, consoleType: $consoleType, durationMinutes: $durationMinutes, price: $price, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$RentalPackageCopyWith<$Res> implements $RentalPackageCopyWith<$Res> {
  factory _$RentalPackageCopyWith(_RentalPackage value, $Res Function(_RentalPackage) _then) = __$RentalPackageCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String consoleType, int durationMinutes, int price, bool isActive
});




}
/// @nodoc
class __$RentalPackageCopyWithImpl<$Res>
    implements _$RentalPackageCopyWith<$Res> {
  __$RentalPackageCopyWithImpl(this._self, this._then);

  final _RentalPackage _self;
  final $Res Function(_RentalPackage) _then;

/// Create a copy of RentalPackage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? consoleType = null,Object? durationMinutes = null,Object? price = null,Object? isActive = null,}) {
  return _then(_RentalPackage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,consoleType: null == consoleType ? _self.consoleType : consoleType // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Product {

 String get id; String get name; String get category; int get price; int? get stock; bool get isActive;
/// Create a copy of Product
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductCopyWith<Product> get copyWith => _$ProductCopyWithImpl<Product>(this as Product, _$identity);

  /// Serializes this Product to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Product;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Product&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.stock, _this.stock) || other.stock == _this.stock)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Product;
  return Object.hash(runtimeType,_this.id,_this.name,_this.category,_this.price,_this.stock,_this.isActive);
}

@override
String toString() {
  final _this = this as Product;
  return 'Product(id: ${_this.id}, name: ${_this.name}, category: ${_this.category}, price: ${_this.price}, stock: ${_this.stock}, isActive: ${_this.isActive})';
}


}

/// @nodoc
abstract mixin class $ProductCopyWith<$Res>  {
  factory $ProductCopyWith(Product value, $Res Function(Product) _then) = _$ProductCopyWithImpl;
@useResult
$Res call({
 String id, String name, String category, int price, int? stock, bool isActive
});




}
/// @nodoc
class _$ProductCopyWithImpl<$Res>
    implements $ProductCopyWith<$Res> {
  _$ProductCopyWithImpl(this._self, this._then);

  final Product _self;
  final $Res Function(Product) _then;

/// Create a copy of Product
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? category = null,Object? price = null,Object? stock = freezed,Object? isActive = null,}) {
  return _then(Product(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Product].
extension ProductPatterns on Product {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Product value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Product() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Product value)  $default,){
final _that = this;
switch (_that) {
case _Product():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Product value)?  $default,){
final _that = this;
switch (_that) {
case _Product() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String category,  int price,  int? stock,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Product() when $default != null:
return $default(_that.id,_that.name,_that.category,_that.price,_that.stock,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String category,  int price,  int? stock,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _Product():
return $default(_that.id,_that.name,_that.category,_that.price,_that.stock,_that.isActive);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String category,  int price,  int? stock,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _Product() when $default != null:
return $default(_that.id,_that.name,_that.category,_that.price,_that.stock,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Product extends Product {
  const _Product({this.id = '', this.name = '', this.category = '', this.price = 0, this.stock, this.isActive = true}): super._();
  factory _Product.fromJson(Map<String, dynamic> json) => _$ProductFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String name;
@override@JsonKey() final  String category;
@override@JsonKey() final  int price;
@override final  int? stock;
@override@JsonKey() final  bool isActive;

/// Create a copy of Product
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductCopyWith<_Product> get copyWith => __$ProductCopyWithImpl<_Product>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProductToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Product&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.category, category) || other.category == category)&&(identical(other.price, price) || other.price == price)&&(identical(other.stock, stock) || other.stock == stock)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,category,price,stock,isActive);
}

@override
String toString() {
    return 'Product(id: $id, name: $name, category: $category, price: $price, stock: $stock, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$ProductCopyWith<$Res> implements $ProductCopyWith<$Res> {
  factory _$ProductCopyWith(_Product value, $Res Function(_Product) _then) = __$ProductCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String category, int price, int? stock, bool isActive
});




}
/// @nodoc
class __$ProductCopyWithImpl<$Res>
    implements _$ProductCopyWith<$Res> {
  __$ProductCopyWithImpl(this._self, this._then);

  final _Product _self;
  final $Res Function(_Product) _then;

/// Create a copy of Product
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? category = null,Object? price = null,Object? stock = freezed,Object? isActive = null,}) {
  return _then(_Product(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,stock: freezed == stock ? _self.stock : stock // ignore: cast_nullable_to_non_nullable
as int?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
