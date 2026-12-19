// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pagination _$PaginationFromJson(Map<String, dynamic> json) => Pagination(
  page: (json['page'] as num?)?.toInt() ?? 0,
  limit: (json['limit'] as num?)?.toInt() ?? 0,
  total: (json['total'] as num?)?.toInt() ?? 0,
  totalPages: (json['total_pages'] as num?)?.toInt() ?? 0,
);

User _$UserFromJson(Map<String, dynamic> json) => User(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  name: json['name'] as String? ?? '',
  username: json['username'] as String? ?? '',
  role: json['role'] as String? ?? '',
  isActive: json['is_active'] as bool? ?? false,
  lastLoginAt: json['last_login_at'] == null
      ? null
      : DateTime.parse(json['last_login_at'] as String),
  isPlatformAdmin: json['is_platform_admin'] as bool? ?? false,
  mustChangePassword: json['must_change_password'] as bool? ?? false,
  stationScope: json['station_scope'] as String? ?? 'all',
);

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'username': instance.username,
  'role': instance.role,
  'is_active': instance.isActive,
  'last_login_at': instance.lastLoginAt?.toIso8601String(),
  'created_at': instance.createdAt.toIso8601String(),
  'is_platform_admin': instance.isPlatformAdmin,
  'must_change_password': instance.mustChangePassword,
  'station_scope': instance.stationScope,
};

Tenant _$TenantFromJson(Map<String, dynamic> json) => Tenant(
  id: json['id'] as String,
  name: json['name'] as String? ?? '',
  slug: json['slug'] as String? ?? '',
  status: json['status'] as String? ?? '',
  trialEndsAt: json['trial_ends_at'] == null
      ? null
      : DateTime.parse(json['trial_ends_at'] as String),
  daysLeft: (json['days_left'] as num?)?.toInt(),
  isPlatform: json['is_platform'] as bool? ?? false,
  syncMode: json['sync_mode'] as String? ?? 'none',
  paidUntil: json['paid_until'] == null
      ? null
      : DateTime.parse(json['paid_until'] as String),
  plan: json['plan'] as String? ?? '',
  access: json['access'] as String?,
);

Map<String, dynamic> _$TenantToJson(Tenant instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'slug': instance.slug,
  'status': instance.status,
  'trial_ends_at': instance.trialEndsAt?.toIso8601String(),
  'days_left': instance.daysLeft,
  'is_platform': instance.isPlatform,
  'sync_mode': instance.syncMode,
  'paid_until': instance.paidUntil?.toIso8601String(),
  'plan': instance.plan,
  'access': instance.access,
};

LoginResponse _$LoginResponseFromJson(Map<String, dynamic> json) =>
    LoginResponse(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      token: json['token'] as String? ?? '',
      mustChangePassword: json['must_change_password'] as bool? ?? false,
      tenant: json['tenant'] == null
          ? null
          : Tenant.fromJson(json['tenant'] as Map<String, dynamic>),
    );

Settings _$SettingsFromJson(Map<String, dynamic> json) => Settings(
  updatedAt: DateTime.parse(json['updated_at'] as String),
  businessName: json['business_name'] as String? ?? '',
  address: json['address'] as String? ?? '',
  phone: json['phone'] as String? ?? '',
  warnBeforeMinutes: (json['warn_before_minutes'] as num?)?.toInt() ?? 0,
  taxPercent: (json['tax_percent'] as num?)?.toDouble() ?? 0,
  receiptFooter: json['receipt_footer'] as String? ?? '',
  idleMessage: json['idle_message'] as String? ?? '',
  bookingHoldMinutes: (json['booking_hold_minutes'] as num?)?.toInt() ?? 0,
  pcOfflineGraceMinutes:
      (json['pc_offline_grace_minutes'] as num?)?.toInt() ?? 0,
  loyaltyEnabled: json['loyalty_enabled'] as bool? ?? false,
  loyaltyEarnPerRp: (json['loyalty_earn_per_rp'] as num?)?.toInt(),
  loyaltyPointValueRp: (json['loyalty_point_value_rp'] as num?)?.toInt() ?? 500,
  enableConsole: json['enable_console'] as bool? ?? true,
  enablePc: json['enable_pc'] as bool? ?? true,
  prepayPackages: json['prepay_packages'] as bool? ?? false,
  hasQris: json['has_qris'] as bool? ?? false,
  qrisUpdatedAt: json['qris_updated_at'] == null
      ? null
      : DateTime.parse(json['qris_updated_at'] as String),
);

TvBackground _$TvBackgroundFromJson(Map<String, dynamic> json) => TvBackground(
  background: json['background'] as String? ?? '',
  dim: (json['dim'] as num?)?.toInt() ?? 35,
  image: json['image'] as String? ?? '',
  imageUpdatedAt: json['image_updated_at'] == null
      ? null
      : DateTime.parse(json['image_updated_at'] as String),
  presets:
      (json['presets'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
);

Qris _$QrisFromJson(Map<String, dynamic> json) => Qris(
  image: json['image'] as String? ?? '',
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

RateRule _$RateRuleFromJson(Map<String, dynamic> json) => RateRule(
  id: json['id'] as String,
  ratePlanId: json['rate_plan_id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  days:
      (json['days'] as List<dynamic>?)
          ?.map((e) => (e as num).toInt())
          .toList() ??
      const [],
  startMinute: (json['start_minute'] as num?)?.toInt() ?? 0,
  endMinute: (json['end_minute'] as num?)?.toInt() ?? 0,
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  isActive: json['is_active'] as bool? ?? false,
);

RatePlan _$RatePlanFromJson(Map<String, dynamic> json) => RatePlan(
  id: json['id'] as String,
  name: json['name'] as String? ?? '',
  consoleType: json['console_type'] as String? ?? '',
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  minMinutes: (json['min_minutes'] as num?)?.toInt() ?? 0,
  roundingMinutes: (json['rounding_minutes'] as num?)?.toInt() ?? 0,
  isActive: json['is_active'] as bool? ?? false,
  stationCount: (json['station_count'] as num?)?.toInt() ?? 0,
  rules:
      (json['rules'] as List<dynamic>?)
          ?.map((e) => RateRule.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

PackageItem _$PackageItemFromJson(Map<String, dynamic> json) => PackageItem(
  productId: json['product_id'] as String? ?? '',
  productName: json['product_name'] as String? ?? '',
  productPrice: (json['product_price'] as num?)?.toInt() ?? 0,
  qty: (json['qty'] as num?)?.toInt() ?? 0,
);

RentalPackage _$RentalPackageFromJson(Map<String, dynamic> json) =>
    RentalPackage(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      consoleType: json['console_type'] as String? ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? false,
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => PackageItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      availableDays:
          (json['available_days'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      availableStart: (json['available_start'] as num?)?.toInt() ?? 0,
      availableEnd: (json['available_end'] as num?)?.toInt() ?? 0,
      utcOffsetMinutes: (json['utc_offset_minutes'] as num?)?.toInt() ?? 420,
    );

Product _$ProductFromJson(Map<String, dynamic> json) => Product(
  id: json['id'] as String,
  name: json['name'] as String? ?? '',
  category: json['category'] as String? ?? '',
  price: (json['price'] as num?)?.toInt() ?? 0,
  stock: (json['stock'] as num?)?.toInt(),
  isActive: json['is_active'] as bool? ?? false,
  soldToday: (json['sold_today'] as num?)?.toInt() ?? 0,
);

DeviceBrief _$DeviceBriefFromJson(Map<String, dynamic> json) => DeviceBrief(
  id: json['id'] as String,
  kind: json['kind'] as String? ?? 'tv',
  name: json['name'] as String? ?? '',
  online: json['online'] as bool? ?? false,
  lastSeenAt: json['last_seen_at'] == null
      ? null
      : DateTime.parse(json['last_seen_at'] as String),
);

SessionOrder _$SessionOrderFromJson(Map<String, dynamic> json) => SessionOrder(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  productId: json['product_id'] as String? ?? '',
  productName: json['product_name'] as String? ?? '',
  price: (json['price'] as num?)?.toInt() ?? 0,
  qty: (json['qty'] as num?)?.toInt() ?? 0,
  subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
  note: json['note'] as String? ?? '',
  isCombo: json['is_combo'] as bool? ?? false,
  paid: json['paid'] as bool? ?? false,
);

SessionEvent _$SessionEventFromJson(Map<String, dynamic> json) => SessionEvent(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  sessionId: json['session_id'] as String? ?? '',
  stationId: json['station_id'] as String? ?? '',
  stationName: json['station_name'] as String? ?? '',
  type: json['type'] as String? ?? '',
  message: json['message'] as String? ?? '',
  userName: json['user_name'] as String? ?? '',
);

PlaySession _$PlaySessionFromJson(Map<String, dynamic> json) => PlaySession(
  id: json['id'] as String,
  startedAt: DateTime.parse(json['started_at'] as String),
  serverTime: DateTime.parse(json['server_time'] as String),
  number: json['number'] as String? ?? '',
  stationId: json['station_id'] as String? ?? '',
  billingMode: json['billing_mode'] as String? ?? '',
  status: json['status'] as String? ?? '',
  customerName: json['customer_name'] as String? ?? '',
  packageName: json['package_name'] as String? ?? '',
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  currentPricePerHour: (json['current_price_per_hour'] as num?)?.toInt() ?? 0,
  activeRateName: json['active_rate_name'] as String? ?? '',
  memberId: json['member_id'] as String?,
  memberMinutes: (json['member_minutes'] as num?)?.toInt() ?? 0,
  memberMinutesReturned:
      (json['member_minutes_returned'] as num?)?.toInt() ?? 0,
  minMinutes: (json['min_minutes'] as num?)?.toInt() ?? 0,
  roundingMinutes: (json['rounding_minutes'] as num?)?.toInt() ?? 0,
  bookedMinutes: (json['booked_minutes'] as num?)?.toInt() ?? 0,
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
  rentalPaid: (json['rental_paid'] as num?)?.toInt() ?? 0,
  paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
  amountDue: (json['amount_due'] as num?)?.toInt(),
  note: json['note'] as String? ?? '',
  orders:
      (json['orders'] as List<dynamic>?)
          ?.map((e) => SessionOrder.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  events:
      (json['events'] as List<dynamic>?)
          ?.map((e) => SessionEvent.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

BookingBrief _$BookingBriefFromJson(Map<String, dynamic> json) => BookingBrief(
  id: json['id'] as String,
  startAt: DateTime.parse(json['start_at'] as String),
  endAt: DateTime.parse(json['end_at'] as String),
  customerName: json['customer_name'] as String? ?? '',
  durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
);

Station _$StationFromJson(Map<String, dynamic> json) => Station(
  id: json['id'] as String,
  serverTime: DateTime.parse(json['server_time'] as String),
  code: json['code'] as String? ?? '',
  name: json['name'] as String? ?? '',
  kind: json['kind'] as String? ?? 'console',
  consoleType: json['console_type'] as String? ?? '',
  ratePlanId: json['rate_plan_id'] as String? ?? '',
  ratePlanName: json['rate_plan_name'] as String? ?? '',
  pricePerHour: (json['price_per_hour'] as num?)?.toInt() ?? 0,
  basePricePerHour: (json['base_price_per_hour'] as num?)?.toInt() ?? 0,
  activeRateName: json['active_rate_name'] as String? ?? '',
  nextBooking: json['next_booking'] == null
      ? null
      : BookingBrief.fromJson(json['next_booking'] as Map<String, dynamic>),
  sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
  isActive: json['is_active'] as bool? ?? false,
  note: json['note'] as String? ?? '',
  iotEnabled: json['iot_enabled'] as bool? ?? false,
  iotProvider: json['iot_provider'] as String? ?? '',
  iotEndpoint: json['iot_endpoint'] as String? ?? '',
  iotDeviceId: json['iot_device_id'] as String? ?? '',
  iotTokenSet: json['iot_token_set'] as bool? ?? false,
  iotAutoOn: json['iot_auto_on'] as bool? ?? false,
  iotAutoOff: json['iot_auto_off'] as bool? ?? false,
  iotOffDelaySec: (json['iot_off_delay_sec'] as num?)?.toInt(),
  status: json['status'] as String? ?? '',
  device: json['device'] == null
      ? null
      : DeviceBrief.fromJson(json['device'] as Map<String, dynamic>),
  session: json['session'] == null
      ? null
      : PlaySession.fromJson(json['session'] as Map<String, dynamic>),
  transaction: json['transaction'] == null
      ? null
      : Transaction.fromJson(json['transaction'] as Map<String, dynamic>),
);

StationPowerResult _$StationPowerResultFromJson(Map<String, dynamic> json) =>
    StationPowerResult(
      stationId: json['station_id'] as String? ?? '',
      stationCode: json['station_code'] as String? ?? '',
      action: json['action'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      tvNotified: json['tv_notified'] as bool? ?? false,
    );

HdmiInput _$HdmiInputFromJson(Map<String, dynamic> json) =>
    HdmiInput(id: json['id'] as String, label: json['label'] as String? ?? '');

DeviceSpecs _$DeviceSpecsFromJson(Map<String, dynamic> json) => DeviceSpecs(
  hostname: json['hostname'] as String? ?? '',
  os: json['os'] as String? ?? '',
  cpu: json['cpu'] as String? ?? '',
  ramGb: (json['ram_gb'] as num?)?.toDouble() ?? 0,
  gpu: json['gpu'] as String? ?? '',
  mac: json['mac'] as String? ?? '',
);

Device _$DeviceFromJson(Map<String, dynamic> json) => Device(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  kind: json['kind'] as String? ?? 'tv',
  specs: json['specs'] == null
      ? null
      : DeviceSpecs.fromJson(json['specs'] as Map<String, dynamic>),
  name: json['name'] as String? ?? '',
  pairCode: json['pair_code'] as String?,
  stationId: json['station_id'] as String?,
  stationName: json['station_name'] as String? ?? '',
  model: json['model'] as String? ?? '',
  appVersion: json['app_version'] as String? ?? '',
  ipAddress: json['ip_address'] as String? ?? '',
  hdmiInputs:
      (json['hdmi_inputs'] as List<dynamic>?)
          ?.map((e) => HdmiInput.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hdmiInputId: json['hdmi_input_id'] as String? ?? '',
  online: json['online'] as bool? ?? false,
  lastSeenAt: json['last_seen_at'] == null
      ? null
      : DateTime.parse(json['last_seen_at'] as String),
  pairedAt: json['paired_at'] == null
      ? null
      : DateTime.parse(json['paired_at'] as String),
);

CallItem _$CallItemFromJson(Map<String, dynamic> json) => CallItem(
  productId: json['product_id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  qty: (json['qty'] as num?)?.toInt() ?? 0,
  price: (json['price'] as num?)?.toInt() ?? 0,
);

DeviceCall _$DeviceCallFromJson(Map<String, dynamic> json) => DeviceCall(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  deviceId: json['device_id'] as String?,
  stationId: json['station_id'] as String?,
  stationName: json['station_name'] as String? ?? '',
  source: json['source'] as String? ?? '',
  kind: json['kind'] as String? ?? '',
  message: json['message'] as String? ?? '',
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => CallItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  packageId: json['package_id'] as String?,
  packageName: json['package_name'] as String? ?? '',
  actionable: json['actionable'] as bool? ?? false,
  status: json['status'] as String? ?? '',
  handledBy: json['handled_by'] as String? ?? '',
  handledAt: json['handled_at'] == null
      ? null
      : DateTime.parse(json['handled_at'] as String),
);

TransactionItem _$TransactionItemFromJson(Map<String, dynamic> json) =>
    TransactionItem(
      id: json['id'] as String,
      kind: json['kind'] as String? ?? '',
      productId: json['product_id'] as String?,
      name: json['name'] as String? ?? '',
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
    );

Transaction _$TransactionFromJson(Map<String, dynamic> json) => Transaction(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  number: json['number'] as String? ?? '',
  sessionId: json['session_id'] as String?,
  stationName: json['station_name'] as String? ?? '',
  customerName: json['customer_name'] as String? ?? '',
  rentalAmount: (json['rental_amount'] as num?)?.toInt() ?? 0,
  fnbAmount: (json['fnb_amount'] as num?)?.toInt() ?? 0,
  discount: (json['discount'] as num?)?.toInt() ?? 0,
  tax: (json['tax'] as num?)?.toInt() ?? 0,
  total: (json['total'] as num?)?.toInt() ?? 0,
  paid: (json['paid'] as num?)?.toInt() ?? 0,
  changeAmount: (json['change_amount'] as num?)?.toInt() ?? 0,
  paymentMethod: json['payment_method'] as String? ?? '',
  playSeconds: (json['play_seconds'] as num?)?.toInt() ?? 0,
  status: json['status'] as String? ?? '',
  note: json['note'] as String? ?? '',
  cashierName: json['cashier_name'] as String? ?? '',
  memberId: json['member_id'] as String?,
  memberName: json['member_name'] as String? ?? '',
  memberBalance: (json['member_balance'] as num?)?.toInt(),
  memberPoints: (json['member_points'] as num?)?.toInt(),
  pointsEarned: (json['points_earned'] as num?)?.toInt() ?? 0,
  pointsRedeemed: (json['points_redeemed'] as num?)?.toInt() ?? 0,
  pointsDiscount: (json['points_discount'] as num?)?.toInt() ?? 0,
  memberTimeMinutes: (json['member_time_minutes'] as num?)?.toInt(),
  boughtMinutes: (json['bought_minutes'] as num?)?.toInt() ?? 0,
  voidedAt: json['voided_at'] == null
      ? null
      : DateTime.parse(json['voided_at'] as String),
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

TransactionSummary _$TransactionSummaryFromJson(Map<String, dynamic> json) =>
    TransactionSummary(
      count: (json['count'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      rental: (json['rental'] as num?)?.toInt() ?? 0,
      fnb: (json['fnb'] as num?)?.toInt() ?? 0,
    );

SeriesPoint _$SeriesPointFromJson(Map<String, dynamic> json) => SeriesPoint(
  label: json['label'] as String? ?? '',
  revenue: (json['revenue'] as num?)?.toInt() ?? 0,
  sessions: (json['sessions'] as num?)?.toInt() ?? 0,
);

NamedValue _$NamedValueFromJson(Map<String, dynamic> json) => NamedValue(
  name: json['name'] as String? ?? '',
  value: (json['value'] as num?)?.toInt() ?? 0,
  count: (json['count'] as num?)?.toInt() ?? 0,
  seconds: (json['seconds'] as num?)?.toInt() ?? 0,
);

Dashboard _$DashboardFromJson(Map<String, dynamic> json) => Dashboard(
  serverTime: DateTime.parse(json['server_time'] as String),
  revenueToday: (json['revenue_today'] as num?)?.toInt() ?? 0,
  revenueYesterday: (json['revenue_yesterday'] as num?)?.toInt() ?? 0,
  rentalToday: (json['rental_today'] as num?)?.toInt() ?? 0,
  fnbToday: (json['fnb_today'] as num?)?.toInt() ?? 0,
  transactionsToday: (json['transactions_today'] as num?)?.toInt() ?? 0,
  sessionsToday: (json['sessions_today'] as num?)?.toInt() ?? 0,
  playSecondsToday: (json['play_seconds_today'] as num?)?.toInt() ?? 0,
  avgTicketToday: (json['avg_ticket_today'] as num?)?.toInt() ?? 0,
  stationsTotal: (json['stations_total'] as num?)?.toInt() ?? 0,
  stationsBusy: (json['stations_busy'] as num?)?.toInt() ?? 0,
  stationsEnded: (json['stations_ended'] as num?)?.toInt() ?? 0,
  devicesOnline: (json['devices_online'] as num?)?.toInt() ?? 0,
  devicesTotal: (json['devices_total'] as num?)?.toInt() ?? 0,
  openCalls: (json['open_calls'] as num?)?.toInt() ?? 0,
  last7Days:
      (json['last_7_days'] as List<dynamic>?)
          ?.map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hourlyToday:
      (json['hourly_today'] as List<dynamic>?)
          ?.map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  topProducts:
      (json['top_products'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  consoleUsage:
      (json['console_usage'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  recentEvents:
      (json['recent_events'] as List<dynamic>?)
          ?.map((e) => SessionEvent.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Report _$ReportFromJson(Map<String, dynamic> json) => Report(
  from: json['from'] as String? ?? '',
  to: json['to'] as String? ?? '',
  revenue: (json['revenue'] as num?)?.toInt() ?? 0,
  rental: (json['rental'] as num?)?.toInt() ?? 0,
  fnb: (json['fnb'] as num?)?.toInt() ?? 0,
  discount: (json['discount'] as num?)?.toInt() ?? 0,
  transactions: (json['transactions'] as num?)?.toInt() ?? 0,
  sessions: (json['sessions'] as num?)?.toInt() ?? 0,
  playSeconds: (json['play_seconds'] as num?)?.toInt() ?? 0,
  avgSessionSeconds: (json['avg_session_seconds'] as num?)?.toInt() ?? 0,
  avgTicket: (json['avg_ticket'] as num?)?.toInt() ?? 0,
  voided: (json['voided'] as num?)?.toInt() ?? 0,
  topups: (json['topups'] as num?)?.toInt() ?? 0,
  balanceUsed: (json['balance_used'] as num?)?.toInt() ?? 0,
  daily:
      (json['daily'] as List<dynamic>?)
          ?.map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hourly:
      (json['hourly'] as List<dynamic>?)
          ?.map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  byStation:
      (json['by_station'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  byConsole:
      (json['by_console'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  byPaymentMethod:
      (json['by_payment_method'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  topProducts:
      (json['top_products'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  byCashier:
      (json['by_cashier'] as List<dynamic>?)
          ?.map((e) => NamedValue.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Shift _$ShiftFromJson(Map<String, dynamic> json) => Shift(
  id: json['id'] as String,
  openedAt: DateTime.parse(json['opened_at'] as String),
  userName: json['user_name'] as String? ?? '',
  status: json['status'] as String? ?? '',
  openingCash: (json['opening_cash'] as num?)?.toInt() ?? 0,
  closingCash: (json['closing_cash'] as num?)?.toInt(),
  expectedCash: (json['expected_cash'] as num?)?.toInt() ?? 0,
  difference: (json['difference'] as num?)?.toInt(),
  cashSales: (json['cash_sales'] as num?)?.toInt() ?? 0,
  nonCashSales: (json['non_cash_sales'] as num?)?.toInt() ?? 0,
  transactions: (json['transactions'] as num?)?.toInt() ?? 0,
  voided: (json['voided'] as num?)?.toInt() ?? 0,
  topupCash: (json['topup_cash'] as num?)?.toInt() ?? 0,
  topupNonCash: (json['topup_non_cash'] as num?)?.toInt() ?? 0,
  byMethod:
      (json['by_method'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, (e as num).toInt()),
      ) ??
      const {},
  note: json['note'] as String? ?? '',
  closedBy: json['closed_by'] as String? ?? '',
  closedAt: json['closed_at'] == null
      ? null
      : DateTime.parse(json['closed_at'] as String),
);

Booking _$BookingFromJson(Map<String, dynamic> json) => Booking(
  id: json['id'] as String,
  startAt: DateTime.parse(json['start_at'] as String),
  endAt: DateTime.parse(json['end_at'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
  stationId: json['station_id'] as String? ?? '',
  stationName: json['station_name'] as String? ?? '',
  memberId: json['member_id'] as String?,
  customerName: json['customer_name'] as String? ?? '',
  phone: json['phone'] as String? ?? '',
  durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
  packageId: json['package_id'] as String?,
  packageName: json['package_name'] as String? ?? '',
  status: json['status'] as String? ?? '',
  sessionId: json['session_id'] as String?,
  note: json['note'] as String? ?? '',
  createdBy: json['created_by'] as String? ?? '',
);

Member _$MemberFromJson(Map<String, dynamic> json) => Member(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  code: json['code'] as String? ?? '',
  name: json['name'] as String? ?? '',
  phone: json['phone'] as String? ?? '',
  balance: (json['balance'] as num?)?.toInt() ?? 0,
  loyaltyPoints: (json['loyalty_points'] as num?)?.toInt() ?? 0,
  timeMinutes: (json['time_minutes'] as num?)?.toInt() ?? 0,
  note: json['note'] as String? ?? '',
  isActive: json['is_active'] as bool? ?? false,
  visits: (json['visits'] as num?)?.toInt() ?? 0,
  totalSpent: (json['total_spent'] as num?)?.toInt() ?? 0,
  lastVisit: json['last_visit'] == null
      ? null
      : DateTime.parse(json['last_visit'] as String),
);

MemberPointLedger _$MemberPointLedgerFromJson(Map<String, dynamic> json) =>
    MemberPointLedger(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      transactionId: json['transaction_id'] as String?,
      delta: (json['delta'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
      kind: json['kind'] as String? ?? '',
      note: json['note'] as String? ?? '',
      userName: json['user_name'] as String? ?? '',
    );

RedeemPointsResult _$RedeemPointsResultFromJson(Map<String, dynamic> json) =>
    RedeemPointsResult(
      memberId: json['member_id'] as String? ?? '',
      mode: json['mode'] as String? ?? '',
      pointsUsed: (json['points_used'] as num?)?.toInt() ?? 0,
      valueRp: (json['value_rp'] as num?)?.toInt() ?? 0,
      pointsAfter: (json['points_after'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
      voucherCode: json['voucher_code'] as String? ?? '',
    );

MemberLedger _$MemberLedgerFromJson(Map<String, dynamic> json) => MemberLedger(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  type: json['type'] as String? ?? '',
  amount: (json['amount'] as num?)?.toInt() ?? 0,
  bonus: (json['bonus'] as num?)?.toInt() ?? 0,
  balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
  paymentMethod: json['payment_method'] as String? ?? '',
  paid: (json['paid'] as num?)?.toInt() ?? 0,
  transactionId: json['transaction_id'] as String?,
  note: json['note'] as String? ?? '',
  userName: json['user_name'] as String? ?? '',
);

MemberDetail _$MemberDetailFromJson(Map<String, dynamic> json) => MemberDetail(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  code: json['code'] as String? ?? '',
  name: json['name'] as String? ?? '',
  phone: json['phone'] as String? ?? '',
  balance: (json['balance'] as num?)?.toInt() ?? 0,
  loyaltyPoints: (json['loyalty_points'] as num?)?.toInt() ?? 0,
  timeMinutes: (json['time_minutes'] as num?)?.toInt() ?? 0,
  note: json['note'] as String? ?? '',
  isActive: json['is_active'] as bool? ?? false,
  visits: (json['visits'] as num?)?.toInt() ?? 0,
  totalSpent: (json['total_spent'] as num?)?.toInt() ?? 0,
  lastVisit: json['last_visit'] == null
      ? null
      : DateTime.parse(json['last_visit'] as String),
  ledger:
      (json['ledger'] as List<dynamic>?)
          ?.map((e) => MemberLedger.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  timeLedger:
      (json['time_ledger'] as List<dynamic>?)
          ?.map((e) => MemberTimeLedger.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Announcement _$AnnouncementFromJson(Map<String, dynamic> json) => Announcement(
  id: json['id'] as String,
  startsAt: DateTime.parse(json['starts_at'] as String),
  title: json['title'] as String? ?? '',
  body: json['body'] as String? ?? '',
  level: json['level'] as String? ?? '',
  endsAt: json['ends_at'] == null
      ? null
      : DateTime.parse(json['ends_at'] as String),
);

PublicConfig _$PublicConfigFromJson(Map<String, dynamic> json) => PublicConfig(
  contactWhatsapp: json['contact_whatsapp'] as String? ?? '',
  whatsappUrl: json['whatsapp_url'] as String? ?? '',
  contactEmail: json['contact_email'] as String? ?? '',
  pricingNote: json['pricing_note'] as String? ?? '',
  showPricing: json['show_pricing'] as bool? ?? false,
  trialDays: (json['trial_days'] as num?)?.toInt() ?? 0,
);

OutageSession _$OutageSessionFromJson(Map<String, dynamic> json) =>
    OutageSession(
      sessionId: json['session_id'] as String? ?? '',
      stationId: json['station_id'] as String? ?? '',
      stationName: json['station_name'] as String? ?? '',
      billingMode: json['billing_mode'] as String? ?? '',
      customerName: json['customer_name'] as String? ?? '',
      held: json['held'] as bool? ?? false,
    );

Outage _$OutageFromJson(Map<String, dynamic> json) => Outage(
  id: json['id'] as String,
  startedAt: DateTime.parse(json['started_at'] as String),
  endedAt: DateTime.parse(json['ended_at'] as String),
  minutes: (json['minutes'] as num?)?.toInt() ?? 0,
  status: json['status'] as String? ?? '',
  resolvedBy: json['resolved_by'] as String? ?? '',
  resolvedAt: json['resolved_at'] == null
      ? null
      : DateTime.parse(json['resolved_at'] as String),
  heldCount: (json['held_count'] as num?)?.toInt() ?? 0,
  sessions:
      (json['sessions'] as List<dynamic>?)
          ?.map((e) => OutageSession.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

BranchSummaryItem _$BranchSummaryItemFromJson(Map<String, dynamic> json) =>
    BranchSummaryItem(
      tenantId: json['tenant_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      status: json['status'] as String? ?? '',
      isCurrent: json['is_current'] as bool? ?? false,
      stationsTotal: (json['stations_total'] as num?)?.toInt() ?? 0,
      stationsBusy: (json['stations_busy'] as num?)?.toInt() ?? 0,
      stationsEnded: (json['stations_ended'] as num?)?.toInt() ?? 0,
      occupancyPercent: (json['occupancy_percent'] as num?)?.toDouble() ?? 0,
      sessionsToday: (json['sessions_today'] as num?)?.toInt() ?? 0,
      revenueToday: (json['revenue_today'] as num?)?.toInt() ?? 0,
      transactionsToday: (json['transactions_today'] as num?)?.toInt() ?? 0,
      revenue30d: (json['revenue_30d'] as num?)?.toInt() ?? 0,
      sessions30d: (json['sessions_30d'] as num?)?.toInt() ?? 0,
    );

BranchesSummary _$BranchesSummaryFromJson(Map<String, dynamic> json) =>
    BranchesSummary(
      serverTime: DateTime.parse(json['server_time'] as String),
      groupName: json['group_name'] as String? ?? '',
      totalBranches: (json['total_branches'] as num?)?.toInt() ?? 0,
      stationsTotal: (json['stations_total'] as num?)?.toInt() ?? 0,
      stationsBusy: (json['stations_busy'] as num?)?.toInt() ?? 0,
      sessionsToday: (json['sessions_today'] as num?)?.toInt() ?? 0,
      revenueToday: (json['revenue_today'] as num?)?.toInt() ?? 0,
      revenue30d: (json['revenue_30d'] as num?)?.toInt() ?? 0,
      branches:
          (json['branches'] as List<dynamic>?)
              ?.map(
                (e) => BranchSummaryItem.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

MemberTimeLedger _$MemberTimeLedgerFromJson(Map<String, dynamic> json) =>
    MemberTimeLedger(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      kind: json['kind'] as String? ?? '',
      deltaMinutes: (json['delta_minutes'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
      transactionId: json['transaction_id'] as String?,
      sessionId: json['session_id'] as String?,
      note: json['note'] as String? ?? '',
      userName: json['user_name'] as String? ?? '',
    );

MonthRecap _$MonthRecapFromJson(Map<String, dynamic> json) => MonthRecap(
  month: (json['month'] as num?)?.toInt() ?? 0,
  label: json['label'] as String? ?? '',
  revenue: (json['revenue'] as num?)?.toInt() ?? 0,
  rental: (json['rental'] as num?)?.toInt() ?? 0,
  fnb: (json['fnb'] as num?)?.toInt() ?? 0,
  discount: (json['discount'] as num?)?.toInt() ?? 0,
  transactions: (json['transactions'] as num?)?.toInt() ?? 0,
  sessions: (json['sessions'] as num?)?.toInt() ?? 0,
  playSeconds: (json['play_seconds'] as num?)?.toInt() ?? 0,
  voided: (json['voided'] as num?)?.toInt() ?? 0,
  topups: (json['topups'] as num?)?.toInt() ?? 0,
  balanceUsed: (json['balance_used'] as num?)?.toInt() ?? 0,
  cashIn: (json['cash_in'] as num?)?.toInt() ?? 0,
  avgTicket: (json['avg_ticket'] as num?)?.toInt() ?? 0,
);

MonthlyRecap _$MonthlyRecapFromJson(Map<String, dynamic> json) => MonthlyRecap(
  total: MonthRecap.fromJson(json['total'] as Map<String, dynamic>),
  year: (json['year'] as num?)?.toInt() ?? 0,
  months:
      (json['months'] as List<dynamic>?)
          ?.map((e) => MonthRecap.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

SyncLocalStatus _$SyncLocalStatusFromJson(Map<String, dynamic> json) =>
    SyncLocalStatus(
      enabled: json['enabled'] as bool? ?? false,
      cloudUrl: json['cloud_url'] as String? ?? '',
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      pushedTotal: (json['pushed_total'] as num?)?.toInt() ?? 0,
      lastPushAt: json['last_push_at'] == null
          ? null
          : DateTime.parse(json['last_push_at'] as String),
      lastError: json['last_error'] as String? ?? '',
      lastErrorAt: json['last_error_at'] == null
          ? null
          : DateTime.parse(json['last_error_at'] as String),
      online: json['online'] as bool? ?? false,
    );

SyncCloudStatus _$SyncCloudStatusFromJson(Map<String, dynamic> json) =>
    SyncCloudStatus(
      linked: json['linked'] as bool? ?? false,
      mirror: json['mirror'] as bool? ?? false,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      createdBy: json['created_by'] as String? ?? '',
      lastPushAt: json['last_push_at'] == null
          ? null
          : DateTime.parse(json['last_push_at'] as String),
      lastIp: json['last_ip'] as String? ?? '',
      pushedTotal: (json['pushed_total'] as num?)?.toInt() ?? 0,
    );

SyncStatus _$SyncStatusFromJson(Map<String, dynamic> json) => SyncStatus(
  local: SyncLocalStatus.fromJson(json['local'] as Map<String, dynamic>),
  cloud: SyncCloudStatus.fromJson(json['cloud'] as Map<String, dynamic>),
);
