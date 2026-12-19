// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DeviceState _$DeviceStateFromJson(Map<String, dynamic> json) => _DeviceState(
  deviceId: json['device_id'] as String? ?? '',
  deviceName: json['device_name'] as String? ?? '',
  paired: json['paired'] as bool? ?? false,
  pairCode: json['pair_code'] as String?,
  businessName: json['business_name'] as String? ?? '',
  idleMessage: json['idle_message'] as String? ?? '',
  warnBeforeMinutes: (json['warn_before_minutes'] as num?)?.toInt() ?? 5,
  hdmiInputId: json['hdmi_input_id'] as String? ?? '',
  tvControl: json['tv_control'] == null
      ? const TvControl()
      : TvControl.fromJson(json['tv_control'] as Map<String, dynamic>),
  station: json['station'] == null
      ? null
      : Station.fromJson(json['station'] as Map<String, dynamic>),
  packages:
      (json['packages'] as List<dynamic>?)
          ?.map((e) => RentalPackage.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <RentalPackage>[],
  products:
      (json['products'] as List<dynamic>?)
          ?.map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Product>[],
  tvBackground: json['tv_background'] == null
      ? const TvBackground()
      : TvBackground.fromJson(json['tv_background'] as Map<String, dynamic>),
  serverTime: DateTime.parse(json['server_time'] as String),
  serverUtcOffsetMinutes:
      (readUtcOffsetMinutes(json, 'server_utc_offset_minutes') as num?)
          ?.toInt(),
);

Map<String, dynamic> _$DeviceStateToJson(_DeviceState instance) =>
    <String, dynamic>{
      'device_id': instance.deviceId,
      'device_name': instance.deviceName,
      'paired': instance.paired,
      'pair_code': instance.pairCode,
      'business_name': instance.businessName,
      'idle_message': instance.idleMessage,
      'warn_before_minutes': instance.warnBeforeMinutes,
      'hdmi_input_id': instance.hdmiInputId,
      'tv_control': instance.tvControl.toJson(),
      'station': instance.station?.toJson(),
      'packages': instance.packages.map((e) => e.toJson()).toList(),
      'products': instance.products.map((e) => e.toJson()).toList(),
      'tv_background': instance.tvBackground.toJson(),
      'server_time': instance.serverTime.toIso8601String(),
    };

_TvBackground _$TvBackgroundFromJson(Map<String, dynamic> json) =>
    _TvBackground(
      id: json['id'] as String? ?? '',
      dim: (json['dim'] as num?)?.toInt() ?? 35,
      imageVersion: (json['image_version'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$TvBackgroundToJson(_TvBackground instance) =>
    <String, dynamic>{
      'id': instance.id,
      'dim': instance.dim,
      'image_version': instance.imageVersion,
    };

_Station _$StationFromJson(Map<String, dynamic> json) => _Station(
  id: json['id'] as String? ?? '',
  code: json['code'] as String? ?? '',
  name: json['name'] as String? ?? '',
  consoleType: json['console_type'] as String? ?? '',
  ratePlanName: json['rate_plan_name'] as String? ?? '',
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  basePricePerHour: (json['base_price_per_hour'] as num?)?.toInt() ?? 0,
  activeRateName: json['active_rate_name'] as String? ?? '',
  nextBooking: json['next_booking'] == null
      ? null
      : BookingBrief.fromJson(json['next_booking'] as Map<String, dynamic>),
  status: json['status'] as String? ?? StationStatus.idle,
  note: json['note'] as String? ?? '',
  device: json['device'] == null
      ? null
      : DeviceBrief.fromJson(json['device'] as Map<String, dynamic>),
  session: json['session'] == null
      ? null
      : Session.fromJson(json['session'] as Map<String, dynamic>),
  serverTime: json['server_time'] == null
      ? null
      : DateTime.parse(json['server_time'] as String),
);

Map<String, dynamic> _$StationToJson(_Station instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'name': instance.name,
  'console_type': instance.consoleType,
  'rate_plan_name': instance.ratePlanName,
  'price_per_hour': instance.pricePerHour,
  'base_price_per_hour': instance.basePricePerHour,
  'active_rate_name': instance.activeRateName,
  'next_booking': instance.nextBooking?.toJson(),
  'status': instance.status,
  'note': instance.note,
  'device': instance.device?.toJson(),
  'session': instance.session?.toJson(),
  'server_time': instance.serverTime?.toIso8601String(),
};

_BookingBrief _$BookingBriefFromJson(Map<String, dynamic> json) =>
    _BookingBrief(
      customerName: json['customer_name'] as String? ?? '',
      startAt: DateTime.parse(json['start_at'] as String),
      endAt: DateTime.parse(json['end_at'] as String),
    );

Map<String, dynamic> _$BookingBriefToJson(_BookingBrief instance) =>
    <String, dynamic>{
      'customer_name': instance.customerName,
      'start_at': instance.startAt.toIso8601String(),
      'end_at': instance.endAt.toIso8601String(),
    };

_DeviceBrief _$DeviceBriefFromJson(Map<String, dynamic> json) => _DeviceBrief(
  id: json['id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  online: json['online'] as bool? ?? false,
);

Map<String, dynamic> _$DeviceBriefToJson(_DeviceBrief instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'online': instance.online,
    };

_Session _$SessionFromJson(Map<String, dynamic> json) => _Session(
  id: json['id'] as String? ?? '',
  number: json['number'] as String? ?? '',
  billingMode: json['billing_mode'] as String? ?? BillingMode.open,
  status: json['status'] as String? ?? StationStatus.running,
  customerName: json['customer_name'] as String? ?? '',
  packageName: json['package_name'] as String? ?? '',
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  currentPricePerHour: (json['current_price_per_hour'] as num?)?.toInt() ?? 0,
  activeRateName: json['active_rate_name'] as String? ?? '',
  minMinutes: (json['min_minutes'] as num?)?.toInt() ?? 0,
  roundingMinutes: (json['rounding_minutes'] as num?)?.toInt() ?? 1,
  bookedMinutes: (json['booked_minutes'] as num?)?.toInt() ?? 0,
  startedAt: DateTime.parse(json['started_at'] as String),
  endsAt: json['ends_at'] == null
      ? null
      : DateTime.parse(json['ends_at'] as String),
  endedAt: json['ended_at'] == null
      ? null
      : DateTime.parse(json['ended_at'] as String),
  pausedAt: json['paused_at'] == null
      ? null
      : DateTime.parse(json['paused_at'] as String),
  playedSeconds: (json['played_seconds'] as num?)?.toInt() ?? 0,
  remainingSeconds: (json['remaining_seconds'] as num?)?.toInt(),
  rentalAmount: (json['rental_amount'] as num?)?.toInt() ?? 0,
  fnbAmount: (json['fnb_amount'] as num?)?.toInt() ?? 0,
  totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
  prepaid: json['prepaid'] as bool? ?? false,
  amountDue: (json['amount_due'] as num?)?.toInt(),
  note: json['note'] as String? ?? '',
  orders:
      (json['orders'] as List<dynamic>?)
          ?.map((e) => SessionOrder.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SessionOrder>[],
  serverTime: DateTime.parse(json['server_time'] as String),
);

Map<String, dynamic> _$SessionToJson(_Session instance) => <String, dynamic>{
  'id': instance.id,
  'number': instance.number,
  'billing_mode': instance.billingMode,
  'status': instance.status,
  'customer_name': instance.customerName,
  'package_name': instance.packageName,
  'price_per_hour': instance.pricePerHour,
  'current_price_per_hour': instance.currentPricePerHour,
  'active_rate_name': instance.activeRateName,
  'min_minutes': instance.minMinutes,
  'rounding_minutes': instance.roundingMinutes,
  'booked_minutes': instance.bookedMinutes,
  'started_at': instance.startedAt.toIso8601String(),
  'ends_at': instance.endsAt?.toIso8601String(),
  'ended_at': instance.endedAt?.toIso8601String(),
  'paused_at': instance.pausedAt?.toIso8601String(),
  'played_seconds': instance.playedSeconds,
  'remaining_seconds': instance.remainingSeconds,
  'rental_amount': instance.rentalAmount,
  'fnb_amount': instance.fnbAmount,
  'total_amount': instance.totalAmount,
  'prepaid': instance.prepaid,
  'amount_due': instance.amountDue,
  'note': instance.note,
  'orders': instance.orders.map((e) => e.toJson()).toList(),
  'server_time': instance.serverTime.toIso8601String(),
};

_SessionOrder _$SessionOrderFromJson(Map<String, dynamic> json) =>
    _SessionOrder(
      id: json['id'] as String? ?? '',
      productId: json['product_id'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$SessionOrderToJson(_SessionOrder instance) =>
    <String, dynamic>{
      'id': instance.id,
      'product_id': instance.productId,
      'product_name': instance.productName,
      'price': instance.price,
      'qty': instance.qty,
      'subtotal': instance.subtotal,
    };

_RentalPackage _$RentalPackageFromJson(Map<String, dynamic> json) =>
    _RentalPackage(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      consoleType: json['console_type'] as String? ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );

Map<String, dynamic> _$RentalPackageToJson(_RentalPackage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'console_type': instance.consoleType,
      'duration_minutes': instance.durationMinutes,
      'price': instance.price,
      'is_active': instance.isActive,
    };

_Product _$ProductFromJson(Map<String, dynamic> json) => _Product(
  id: json['id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  category: json['category'] as String? ?? '',
  price: (json['price'] as num?)?.toInt() ?? 0,
  stock: (json['stock'] as num?)?.toInt(),
  isActive: json['is_active'] as bool? ?? true,
);

Map<String, dynamic> _$ProductToJson(_Product instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'category': instance.category,
  'price': instance.price,
  'stock': instance.stock,
  'is_active': instance.isActive,
};
