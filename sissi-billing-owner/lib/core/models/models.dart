// Bentuk data dari server Go — padanan sissi-billing-web/src/types/api.ts.
// Semua uang dalam rupiah (bilangan bulat).
import 'package:json_annotation/json_annotation.dart';

part 'models.g.dart';

@JsonSerializable(createToJson: false)
class Pagination {
  const Pagination({
    this.page = 0,
    this.limit = 0,
    this.total = 0,
    this.totalPages = 0,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) =>
      _$PaginationFromJson(json);

  final int page;
  final int limit;
  final int total;
  final int totalPages;
}

@JsonSerializable()
class User {
  const User({
    required this.id,
    required this.createdAt,
    this.name = '',
    this.username = '',
    this.role = '',
    this.isActive = false,
    this.lastLoginAt,
    this.isPlatformAdmin = false,
    this.mustChangePassword = false,
    this.stationScope = 'all',
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  final String id;
  final String name;
  final String username;
  final String role;
  final bool isActive;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final bool isPlatformAdmin;
  final bool mustChangePassword;
  final String stationScope;

  Map<String, dynamic> toJson() => _$UserToJson(this);
}

@JsonSerializable()
class Tenant {
  const Tenant({
    required this.id,
    this.name = '',
    this.slug = '',
    this.status = '',
    this.trialEndsAt,
    this.daysLeft,
    this.isPlatform = false,
    this.syncMode = 'none',
    this.paidUntil,
    this.plan = '',
    this.access,
  });

  factory Tenant.fromJson(Map<String, dynamic> json) => _$TenantFromJson(json);

  final String id;
  final String name;
  final String slug;
  final String status;
  final DateTime? trialEndsAt;
  final int? daysLeft;
  final bool isPlatform;
  final String syncMode;
  final DateTime? paidUntil;
  final String plan;
  final String? access;

  Map<String, dynamic> toJson() => _$TenantToJson(this);
}

@JsonSerializable(createToJson: false)
class LoginResponse {
  const LoginResponse({
    required this.user,
    this.token = '',
    this.mustChangePassword = false,
    this.tenant,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) =>
      _$LoginResponseFromJson(json);

  final String token;
  final User user;
  final bool mustChangePassword;
  final Tenant? tenant;
}

@JsonSerializable(createToJson: false)
class Settings {
  const Settings({
    required this.updatedAt,
    this.businessName = '',
    this.address = '',
    this.phone = '',
    this.warnBeforeMinutes = 0,
    this.taxPercent = 0,
    this.receiptFooter = '',
    this.idleMessage = '',
    this.bookingHoldMinutes = 0,
    this.pcOfflineGraceMinutes = 0,
    this.loyaltyEnabled = false,
    this.loyaltyEarnPerRp,
    this.loyaltyPointValueRp = 500,
    this.enableConsole = true,
    this.enablePc = true,
    this.prepayPackages = false,
    this.hasQris = false,
    this.qrisUpdatedAt,
  });

  factory Settings.fromJson(Map<String, dynamic> json) =>
      _$SettingsFromJson(json);

  final String businessName;
  final String address;
  final String phone;
  final int warnBeforeMinutes;
  final double taxPercent;
  final String receiptFooter;
  final String idleMessage;
  final int bookingHoldMinutes;
  final int pcOfflineGraceMinutes;
  final bool loyaltyEnabled;
  final int? loyaltyEarnPerRp;
  final int loyaltyPointValueRp;
  final bool enableConsole;
  final bool enablePc;

  /// Kasir meminta bayar dulu saat memulai paket.
  final bool prepayPackages;
  final bool hasQris;
  final DateTime? qrisUpdatedAt;
  final DateTime updatedAt;
}

/// GET/PUT /settings/tv-background.
@JsonSerializable(createToJson: false)
class TvBackground {
  const TvBackground({
    this.background = '',
    this.dim = 35,
    this.image = '',
    this.imageUpdatedAt,
    this.presets = const [],
  });

  factory TvBackground.fromJson(Map<String, dynamic> json) =>
      _$TvBackgroundFromJson(json);

  /// '' = animasi bawaan, id gambar bawaan (lihat [presets]), atau 'custom'.
  final String background;

  /// Persen lapisan gelap di atas gambar (0–80).
  final int dim;

  /// Data URL gambar upload ('' = belum ada).
  final String image;
  final DateTime? imageUpdatedAt;
  final List<String> presets;
}

@JsonSerializable(createToJson: false)
class Qris {
  const Qris({this.image = '', this.updatedAt});

  factory Qris.fromJson(Map<String, dynamic> json) => _$QrisFromJson(json);

  final String image;
  final DateTime? updatedAt;
}

@JsonSerializable(createToJson: false)
class RateRule {
  const RateRule({
    required this.id,
    this.ratePlanId = '',
    this.name = '',
    this.days = const [],
    this.startMinute = 0,
    this.endMinute = 0,
    this.pricePerHour = 0,
    this.isActive = false,
  });

  factory RateRule.fromJson(Map<String, dynamic> json) =>
      _$RateRuleFromJson(json);

  final String id;
  final String ratePlanId;
  final String name;
  final List<int> days;
  final int startMinute;
  final int endMinute;
  final int pricePerHour;
  final bool isActive;
}

@JsonSerializable(createToJson: false)
class RatePlan {
  const RatePlan({
    required this.id,
    this.name = '',
    this.consoleType = '',
    this.pricePerHour = 0,
    this.minMinutes = 0,
    this.roundingMinutes = 0,
    this.isActive = false,
    this.stationCount = 0,
    this.rules = const [],
  });

  factory RatePlan.fromJson(Map<String, dynamic> json) =>
      _$RatePlanFromJson(json);

  final String id;
  final String name;
  final String consoleType;
  final int pricePerHour;
  final int minMinutes;
  final int roundingMinutes;
  final bool isActive;
  final int stationCount;
  final List<RateRule> rules;
}

@JsonSerializable(createToJson: false)
class PackageItem {
  const PackageItem({
    this.productId = '',
    this.productName = '',
    this.productPrice = 0,
    this.qty = 0,
  });

  factory PackageItem.fromJson(Map<String, dynamic> json) =>
      _$PackageItemFromJson(json);

  final String productId;
  final String productName;
  final int productPrice;
  final int qty;
}

@JsonSerializable(createToJson: false)
class RentalPackage {
  const RentalPackage({
    required this.id,
    this.name = '',
    this.consoleType = '',
    this.durationMinutes = 0,
    this.price = 0,
    this.isActive = false,
    this.items = const [],
    this.availableDays = const [],
    this.availableStart = 0,
    this.availableEnd = 0,
    this.utcOffsetMinutes = 420,
  });

  factory RentalPackage.fromJson(Map<String, dynamic> json) =>
      _$RentalPackageFromJson(json);

  final String id;
  final String name;
  final String consoleType;
  final int durationMinutes;
  final int price;
  final bool isActive;
  final List<PackageItem> items;

  /// Hari boleh dimulai (1 = Senin … 7 = Minggu); kosong = selalu.
  final List<int> availableDays;

  /// Menit sejak 00:00; 0 & 0 = sepanjang hari.
  final int availableStart;
  final int availableEnd;
  final int utcOffsetMinutes;
}

@JsonSerializable(createToJson: false)
class Product {
  const Product({
    required this.id,
    this.name = '',
    this.category = '',
    this.price = 0,
    this.stock,
    this.isActive = false,
    this.soldToday = 0,
  });

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);

  final String id;
  final String name;
  final String category;
  final int price;
  final int? stock;
  final bool isActive;
  final int soldToday;
}

@JsonSerializable(createToJson: false)
class DeviceBrief {
  const DeviceBrief({
    required this.id,
    this.kind = 'tv',
    this.name = '',
    this.online = false,
    this.lastSeenAt,
  });

  factory DeviceBrief.fromJson(Map<String, dynamic> json) =>
      _$DeviceBriefFromJson(json);

  final String id;
  final String kind;
  final String name;
  final bool online;
  final DateTime? lastSeenAt;
}

@JsonSerializable(createToJson: false)
class SessionOrder {
  const SessionOrder({
    required this.id,
    required this.createdAt,
    this.productId = '',
    this.productName = '',
    this.price = 0,
    this.qty = 0,
    this.subtotal = 0,
    this.note = '',
    this.isCombo = false,
    this.paid = false,
  });

  factory SessionOrder.fromJson(Map<String, dynamic> json) =>
      _$SessionOrderFromJson(json);

  final String id;
  final String productId;
  final String productName;
  final int price;
  final int qty;
  final int subtotal;
  final String note;
  final bool isCombo;

  /// Sudah masuk transaksi (dibayar di muka / bayar sebagian).
  final bool paid;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class SessionEvent {
  const SessionEvent({
    required this.id,
    required this.createdAt,
    this.sessionId = '',
    this.stationId = '',
    this.stationName = '',
    this.type = '',
    this.message = '',
    this.userName = '',
  });

  factory SessionEvent.fromJson(Map<String, dynamic> json) =>
      _$SessionEventFromJson(json);

  final String id;
  final String sessionId;
  final String stationId;
  final String stationName;
  final String type;
  final String message;
  final String userName;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class PlaySession {
  const PlaySession({
    required this.id,
    required this.startedAt,
    required this.serverTime,
    this.number = '',
    this.stationId = '',
    this.billingMode = '',
    this.status = '',
    this.customerName = '',
    this.packageName = '',
    this.pricePerHour = 0,
    this.currentPricePerHour = 0,
    this.activeRateName = '',
    this.memberId,
    this.memberMinutes = 0,
    this.memberMinutesReturned = 0,
    this.minMinutes = 0,
    this.roundingMinutes = 0,
    this.bookedMinutes = 0,
    this.endsAt,
    this.endedAt,
    this.pausedAt,
    this.playedSeconds = 0,
    this.remainingSeconds,
    this.rentalAmount = 0,
    this.fnbAmount = 0,
    this.totalAmount = 0,
    this.prepaid = false,
    this.rentalPaid = 0,
    this.paidAmount = 0,
    this.amountDue,
    this.note = '',
    this.orders = const [],
    this.events = const [],
  });

  factory PlaySession.fromJson(Map<String, dynamic> json) =>
      _$PlaySessionFromJson(json);

  final String id;
  final String number;
  final String stationId;
  final String billingMode;
  final String status;
  final String customerName;
  final String packageName;
  final int pricePerHour;
  final int currentPricePerHour;
  final String activeRateName;
  final String? memberId;
  final int memberMinutes;
  final int memberMinutesReturned;
  final int minMinutes;
  final int roundingMinutes;
  final int bookedMinutes;
  final DateTime startedAt;
  final DateTime? endsAt;
  final DateTime? endedAt;
  final DateTime? pausedAt;
  final int playedSeconds;
  final int? remainingSeconds;
  final int rentalAmount;
  final int fnbAmount;
  final int totalAmount;

  /// Dibayar di muka: selesai sendiri saat waktu habis bila [amountDue] 0.
  final bool prepaid;

  /// Sewa yang sudah dibayar.
  final int rentalPaid;

  /// Bagian [totalAmount] yang sudah dibayar dan sisanya (null = server lama).
  final int paidAmount;
  final int? amountDue;
  final String note;
  final List<SessionOrder> orders;
  final List<SessionEvent> events;
  final DateTime serverTime;
}

@JsonSerializable(createToJson: false)
class BookingBrief {
  const BookingBrief({
    required this.id,
    required this.startAt,
    required this.endAt,
    this.customerName = '',
    this.durationMinutes = 0,
  });

  factory BookingBrief.fromJson(Map<String, dynamic> json) =>
      _$BookingBriefFromJson(json);

  final String id;
  final String customerName;
  final DateTime startAt;
  final DateTime endAt;
  final int durationMinutes;
}

@JsonSerializable(createToJson: false)
class Station {
  const Station({
    required this.id,
    required this.serverTime,
    this.code = '',
    this.name = '',
    this.kind = 'console',
    this.consoleType = '',
    this.ratePlanId = '',
    this.ratePlanName = '',
    this.pricePerHour = 0,
    this.basePricePerHour = 0,
    this.activeRateName = '',
    this.nextBooking,
    this.sortOrder = 0,
    this.isActive = false,
    this.note = '',
    this.iotEnabled = false,
    this.iotProvider = '',
    this.iotEndpoint = '',
    this.iotDeviceId = '',
    this.iotTokenSet = false,
    this.iotAutoOn = false,
    this.iotAutoOff = false,
    this.iotOffDelaySec,
    this.status = '',
    this.device,
    this.session,
    this.transaction,
  });

  factory Station.fromJson(Map<String, dynamic> json) =>
      _$StationFromJson(json);

  final String id;
  final String code;
  final String name;
  final String kind;
  final String consoleType;
  final String ratePlanId;
  final String ratePlanName;
  final int pricePerHour;
  final int basePricePerHour;
  final String activeRateName;
  final BookingBrief? nextBooking;
  final int sortOrder;
  final bool isActive;
  final String note;
  final bool iotEnabled;
  final String iotProvider;
  final String iotEndpoint;
  final String iotDeviceId;
  final bool iotTokenSet;
  final bool iotAutoOn;
  final bool iotAutoOff;
  final int? iotOffDelaySec;
  final String status;
  final DeviceBrief? device;
  final PlaySession? session;
  final DateTime serverTime;

  /// Hanya pada jawaban mulai / tambah waktu / bayar yang sekaligus menerima
  /// pembayaran (untuk struk).
  final Transaction? transaction;
}

@JsonSerializable(createToJson: false)
class StationPowerResult {
  const StationPowerResult({
    this.stationId = '',
    this.stationCode = '',
    this.action = '',
    this.provider = '',
    this.tvNotified = false,
  });

  factory StationPowerResult.fromJson(Map<String, dynamic> json) =>
      _$StationPowerResultFromJson(json);

  final String stationId;
  final String stationCode;
  final String action;
  final String provider;
  final bool tvNotified;
}

@JsonSerializable(createToJson: false)
class HdmiInput {
  const HdmiInput({required this.id, this.label = ''});

  factory HdmiInput.fromJson(Map<String, dynamic> json) =>
      _$HdmiInputFromJson(json);

  final String id;
  final String label;
}

@JsonSerializable(createToJson: false)
class DeviceSpecs {
  const DeviceSpecs({
    this.hostname = '',
    this.os = '',
    this.cpu = '',
    this.ramGb = 0,
    this.gpu = '',
    this.mac = '',
  });

  factory DeviceSpecs.fromJson(Map<String, dynamic> json) =>
      _$DeviceSpecsFromJson(json);

  final String hostname;
  final String os;
  final String cpu;
  final double ramGb;
  final String gpu;
  final String mac;
}

@JsonSerializable(createToJson: false)
class Device {
  const Device({
    required this.id,
    required this.createdAt,
    this.kind = 'tv',
    this.specs,
    this.name = '',
    this.pairCode,
    this.stationId,
    this.stationName = '',
    this.model = '',
    this.appVersion = '',
    this.ipAddress = '',
    this.hdmiInputs = const [],
    this.hdmiInputId = '',
    this.online = false,
    this.lastSeenAt,
    this.pairedAt,
  });

  factory Device.fromJson(Map<String, dynamic> json) => _$DeviceFromJson(json);

  final String id;
  final String kind;
  final DeviceSpecs? specs;
  final String name;
  final String? pairCode;
  final String? stationId;
  final String stationName;
  final String model;
  final String appVersion;
  final String ipAddress;
  final List<HdmiInput> hdmiInputs;
  final String hdmiInputId;
  final bool online;
  final DateTime? lastSeenAt;
  final DateTime? pairedAt;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class CallItem {
  const CallItem({
    this.productId = '',
    this.name = '',
    this.qty = 0,
    this.price = 0,
  });

  factory CallItem.fromJson(Map<String, dynamic> json) =>
      _$CallItemFromJson(json);

  final String productId;
  final String name;
  final int qty;
  final int price;
}

@JsonSerializable(createToJson: false)
class DeviceCall {
  const DeviceCall({
    required this.id,
    required this.createdAt,
    this.deviceId,
    this.stationId,
    this.stationName = '',
    this.source = '',
    this.kind = '',
    this.message = '',
    this.items = const [],
    this.packageId,
    this.packageName = '',
    this.actionable = false,
    this.status = '',
    this.handledBy = '',
    this.handledAt,
  });

  factory DeviceCall.fromJson(Map<String, dynamic> json) =>
      _$DeviceCallFromJson(json);

  final String id;
  final String? deviceId;
  final String? stationId;
  final String stationName;
  final String source;
  final String kind;
  final String message;
  final List<CallItem> items;
  final String? packageId;
  final String packageName;
  final bool actionable;
  final String status;
  final String handledBy;
  final DateTime createdAt;
  final DateTime? handledAt;
}

@JsonSerializable(createToJson: false)
class TransactionItem {
  const TransactionItem({
    required this.id,
    this.kind = '',
    this.productId,
    this.name = '',
    this.qty = 0,
    this.price = 0,
    this.subtotal = 0,
  });

  factory TransactionItem.fromJson(Map<String, dynamic> json) =>
      _$TransactionItemFromJson(json);

  final String id;
  final String kind;
  final String? productId;
  final String name;
  final int qty;
  final int price;
  final int subtotal;
}

@JsonSerializable(createToJson: false)
class Transaction {
  const Transaction({
    required this.id,
    required this.createdAt,
    this.number = '',
    this.sessionId,
    this.stationName = '',
    this.customerName = '',
    this.rentalAmount = 0,
    this.fnbAmount = 0,
    this.discount = 0,
    this.tax = 0,
    this.total = 0,
    this.paid = 0,
    this.changeAmount = 0,
    this.paymentMethod = '',
    this.playSeconds = 0,
    this.status = '',
    this.note = '',
    this.cashierName = '',
    this.memberId,
    this.memberName = '',
    this.memberBalance,
    this.memberPoints,
    this.pointsEarned = 0,
    this.pointsRedeemed = 0,
    this.pointsDiscount = 0,
    this.memberTimeMinutes,
    this.boughtMinutes = 0,
    this.voidedAt,
    this.items = const [],
  });

  factory Transaction.fromJson(Map<String, dynamic> json) =>
      _$TransactionFromJson(json);

  final String id;
  final String number;
  final String? sessionId;
  final String stationName;
  final String customerName;
  final int rentalAmount;
  final int fnbAmount;
  final int discount;
  final int tax;
  final int total;
  final int paid;
  final int changeAmount;
  final String paymentMethod;
  final int playSeconds;
  final String status;
  final String note;
  final String cashierName;
  final String? memberId;
  final String memberName;
  final int? memberBalance;
  final int? memberPoints;
  final int pointsEarned;
  final int pointsRedeemed;
  final int pointsDiscount;
  final int? memberTimeMinutes;
  final int boughtMinutes;
  final DateTime createdAt;
  final DateTime? voidedAt;
  final List<TransactionItem> items;
}

@JsonSerializable(createToJson: false)
class TransactionSummary {
  const TransactionSummary({
    this.count = 0,
    this.total = 0,
    this.rental = 0,
    this.fnb = 0,
  });

  factory TransactionSummary.fromJson(Map<String, dynamic> json) =>
      _$TransactionSummaryFromJson(json);

  final int count;
  final int total;
  final int rental;
  final int fnb;
}

@JsonSerializable(createToJson: false)
class SeriesPoint {
  const SeriesPoint({this.label = '', this.revenue = 0, this.sessions = 0});

  factory SeriesPoint.fromJson(Map<String, dynamic> json) =>
      _$SeriesPointFromJson(json);

  final String label;
  final int revenue;
  final int sessions;
}

@JsonSerializable(createToJson: false)
class NamedValue {
  const NamedValue({
    this.name = '',
    this.value = 0,
    this.count = 0,
    this.seconds = 0,
  });

  factory NamedValue.fromJson(Map<String, dynamic> json) =>
      _$NamedValueFromJson(json);

  final String name;
  final int value;
  final int count;
  final int seconds;
}

@JsonSerializable(createToJson: false)
class Dashboard {
  const Dashboard({
    required this.serverTime,
    this.revenueToday = 0,
    this.revenueYesterday = 0,
    this.rentalToday = 0,
    this.fnbToday = 0,
    this.transactionsToday = 0,
    this.sessionsToday = 0,
    this.playSecondsToday = 0,
    this.avgTicketToday = 0,
    this.stationsTotal = 0,
    this.stationsBusy = 0,
    this.stationsEnded = 0,
    this.devicesOnline = 0,
    this.devicesTotal = 0,
    this.openCalls = 0,
    this.last7Days = const [],
    this.hourlyToday = const [],
    this.topProducts = const [],
    this.consoleUsage = const [],
    this.recentEvents = const [],
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) =>
      _$DashboardFromJson(json);

  final int revenueToday;
  final int revenueYesterday;
  final int rentalToday;
  final int fnbToday;
  final int transactionsToday;
  final int sessionsToday;
  final int playSecondsToday;
  final int avgTicketToday;
  final int stationsTotal;
  final int stationsBusy;
  final int stationsEnded;
  final int devicesOnline;
  final int devicesTotal;
  final int openCalls;
  @JsonKey(name: 'last_7_days')
  final List<SeriesPoint> last7Days;
  final List<SeriesPoint> hourlyToday;
  final List<NamedValue> topProducts;
  final List<NamedValue> consoleUsage;
  final List<SessionEvent> recentEvents;
  final DateTime serverTime;
}

@JsonSerializable(createToJson: false)
class Report {
  const Report({
    this.from = '',
    this.to = '',
    this.revenue = 0,
    this.rental = 0,
    this.fnb = 0,
    this.discount = 0,
    this.transactions = 0,
    this.sessions = 0,
    this.playSeconds = 0,
    this.avgSessionSeconds = 0,
    this.avgTicket = 0,
    this.voided = 0,
    this.topups = 0,
    this.balanceUsed = 0,
    this.daily = const [],
    this.hourly = const [],
    this.byStation = const [],
    this.byConsole = const [],
    this.byPaymentMethod = const [],
    this.topProducts = const [],
    this.byCashier = const [],
  });

  factory Report.fromJson(Map<String, dynamic> json) => _$ReportFromJson(json);

  final String from;
  final String to;
  final int revenue;
  final int rental;
  final int fnb;
  final int discount;
  final int transactions;
  final int sessions;
  final int playSeconds;
  final int avgSessionSeconds;
  final int avgTicket;
  final int voided;
  final int topups;
  final int balanceUsed;
  final List<SeriesPoint> daily;
  final List<SeriesPoint> hourly;
  final List<NamedValue> byStation;
  final List<NamedValue> byConsole;
  final List<NamedValue> byPaymentMethod;
  final List<NamedValue> topProducts;
  final List<NamedValue> byCashier;
}

@JsonSerializable(createToJson: false)
class Shift {
  const Shift({
    required this.id,
    required this.openedAt,
    this.userName = '',
    this.status = '',
    this.openingCash = 0,
    this.closingCash,
    this.expectedCash = 0,
    this.difference,
    this.cashSales = 0,
    this.nonCashSales = 0,
    this.transactions = 0,
    this.voided = 0,
    this.topupCash = 0,
    this.topupNonCash = 0,
    this.byMethod = const {},
    this.note = '',
    this.closedBy = '',
    this.closedAt,
  });

  factory Shift.fromJson(Map<String, dynamic> json) => _$ShiftFromJson(json);

  final String id;
  final String userName;
  final String status;
  final int openingCash;
  final int? closingCash;
  final int expectedCash;
  final int? difference;
  final int cashSales;
  final int nonCashSales;
  final int transactions;
  final int voided;
  final int topupCash;
  final int topupNonCash;
  final Map<String, int> byMethod;
  final String note;
  final String closedBy;
  final DateTime openedAt;
  final DateTime? closedAt;
}

@JsonSerializable(createToJson: false)
class Booking {
  const Booking({
    required this.id,
    required this.startAt,
    required this.endAt,
    required this.createdAt,
    this.stationId = '',
    this.stationName = '',
    this.memberId,
    this.customerName = '',
    this.phone = '',
    this.durationMinutes = 0,
    this.packageId,
    this.packageName = '',
    this.status = '',
    this.sessionId,
    this.note = '',
    this.createdBy = '',
  });

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);

  final String id;
  final String stationId;
  final String stationName;
  final String? memberId;
  final String customerName;
  final String phone;
  final DateTime startAt;
  final DateTime endAt;
  final int durationMinutes;
  final String? packageId;
  final String packageName;
  final String status;
  final String? sessionId;
  final String note;
  final String createdBy;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class Member {
  const Member({
    required this.id,
    required this.createdAt,
    this.code = '',
    this.name = '',
    this.phone = '',
    this.balance = 0,
    this.loyaltyPoints = 0,
    this.timeMinutes = 0,
    this.note = '',
    this.isActive = false,
    this.visits = 0,
    this.totalSpent = 0,
    this.lastVisit,
  });

  factory Member.fromJson(Map<String, dynamic> json) => _$MemberFromJson(json);

  final String id;
  final String code;
  final String name;
  final String phone;
  final int balance;
  final int loyaltyPoints;
  final int timeMinutes;
  final String note;
  final bool isActive;
  final int visits;
  final int totalSpent;
  final DateTime? lastVisit;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class MemberPointLedger {
  const MemberPointLedger({
    required this.id,
    required this.createdAt,
    this.transactionId,
    this.delta = 0,
    this.balanceAfter = 0,
    this.kind = '',
    this.note = '',
    this.userName = '',
  });

  factory MemberPointLedger.fromJson(Map<String, dynamic> json) =>
      _$MemberPointLedgerFromJson(json);

  final String id;
  final String? transactionId;
  final int delta;
  final int balanceAfter;
  final String kind;
  final String note;
  final String userName;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class RedeemPointsResult {
  const RedeemPointsResult({
    this.memberId = '',
    this.mode = '',
    this.pointsUsed = 0,
    this.valueRp = 0,
    this.pointsAfter = 0,
    this.balanceAfter = 0,
    this.voucherCode = '',
  });

  factory RedeemPointsResult.fromJson(Map<String, dynamic> json) =>
      _$RedeemPointsResultFromJson(json);

  final String memberId;
  final String mode;
  final int pointsUsed;
  final int valueRp;
  final int pointsAfter;
  final int balanceAfter;
  final String voucherCode;
}

@JsonSerializable(createToJson: false)
class MemberLedger {
  const MemberLedger({
    required this.id,
    required this.createdAt,
    this.type = '',
    this.amount = 0,
    this.bonus = 0,
    this.balanceAfter = 0,
    this.paymentMethod = '',
    this.paid = 0,
    this.transactionId,
    this.note = '',
    this.userName = '',
  });

  factory MemberLedger.fromJson(Map<String, dynamic> json) =>
      _$MemberLedgerFromJson(json);

  final String id;
  final String type;
  final int amount;
  final int bonus;
  final int balanceAfter;
  final String paymentMethod;
  final int paid;
  final String? transactionId;
  final String note;
  final String userName;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class MemberDetail {
  const MemberDetail({
    required this.id,
    required this.createdAt,
    this.code = '',
    this.name = '',
    this.phone = '',
    this.balance = 0,
    this.loyaltyPoints = 0,
    this.timeMinutes = 0,
    this.note = '',
    this.isActive = false,
    this.visits = 0,
    this.totalSpent = 0,
    this.lastVisit,
    this.ledger = const [],
    this.timeLedger = const [],
  });

  factory MemberDetail.fromJson(Map<String, dynamic> json) =>
      _$MemberDetailFromJson(json);

  final String id;
  final String code;
  final String name;
  final String phone;
  final int balance;
  final int loyaltyPoints;
  final int timeMinutes;
  final String note;
  final bool isActive;
  final int visits;
  final int totalSpent;
  final DateTime? lastVisit;
  final DateTime createdAt;
  final List<MemberLedger> ledger;
  final List<MemberTimeLedger> timeLedger;
}

@JsonSerializable(createToJson: false)
class Announcement {
  const Announcement({
    required this.id,
    required this.startsAt,
    this.title = '',
    this.body = '',
    this.level = '',
    this.endsAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) =>
      _$AnnouncementFromJson(json);

  final String id;
  final String title;
  final String body;
  final String level;
  final DateTime startsAt;
  final DateTime? endsAt;
}

@JsonSerializable(createToJson: false)
class PublicConfig {
  const PublicConfig({
    this.contactWhatsapp = '',
    this.whatsappUrl = '',
    this.contactEmail = '',
    this.pricingNote = '',
    this.showPricing = false,
    this.trialDays = 0,
  });

  factory PublicConfig.fromJson(Map<String, dynamic> json) =>
      _$PublicConfigFromJson(json);

  final String contactWhatsapp;
  final String whatsappUrl;
  final String contactEmail;
  final String pricingNote;
  final bool showPricing;
  final int trialDays;
}

@JsonSerializable(createToJson: false)
class OutageSession {
  const OutageSession({
    this.sessionId = '',
    this.stationId = '',
    this.stationName = '',
    this.billingMode = '',
    this.customerName = '',
    this.held = false,
  });

  factory OutageSession.fromJson(Map<String, dynamic> json) =>
      _$OutageSessionFromJson(json);

  final String sessionId;
  final String stationId;
  final String stationName;
  final String billingMode;
  final String customerName;
  final bool held;
}

@JsonSerializable(createToJson: false)
class Outage {
  const Outage({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    this.minutes = 0,
    this.status = '',
    this.resolvedBy = '',
    this.resolvedAt,
    this.heldCount = 0,
    this.sessions = const [],
  });

  factory Outage.fromJson(Map<String, dynamic> json) => _$OutageFromJson(json);

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final int minutes;
  final String status;
  final String resolvedBy;
  final DateTime? resolvedAt;
  final int heldCount;
  final List<OutageSession> sessions;
}

@JsonSerializable(createToJson: false)
class BranchSummaryItem {
  const BranchSummaryItem({
    this.tenantId = '',
    this.name = '',
    this.slug = '',
    this.status = '',
    this.isCurrent = false,
    this.stationsTotal = 0,
    this.stationsBusy = 0,
    this.stationsEnded = 0,
    this.occupancyPercent = 0,
    this.sessionsToday = 0,
    this.revenueToday = 0,
    this.transactionsToday = 0,
    this.revenue30d = 0,
    this.sessions30d = 0,
  });

  factory BranchSummaryItem.fromJson(Map<String, dynamic> json) =>
      _$BranchSummaryItemFromJson(json);

  final String tenantId;
  final String name;
  final String slug;
  final String status;
  final bool isCurrent;
  final int stationsTotal;
  final int stationsBusy;
  final int stationsEnded;
  final double occupancyPercent;
  final int sessionsToday;
  final int revenueToday;
  final int transactionsToday;
  @JsonKey(name: 'revenue_30d')
  final int revenue30d;
  @JsonKey(name: 'sessions_30d')
  final int sessions30d;
}

@JsonSerializable(createToJson: false)
class BranchesSummary {
  const BranchesSummary({
    required this.serverTime,
    this.groupName = '',
    this.totalBranches = 0,
    this.stationsTotal = 0,
    this.stationsBusy = 0,
    this.sessionsToday = 0,
    this.revenueToday = 0,
    this.revenue30d = 0,
    this.branches = const [],
  });

  factory BranchesSummary.fromJson(Map<String, dynamic> json) =>
      _$BranchesSummaryFromJson(json);

  final String groupName;
  final int totalBranches;
  final int stationsTotal;
  final int stationsBusy;
  final int sessionsToday;
  final int revenueToday;
  @JsonKey(name: 'revenue_30d')
  final int revenue30d;
  final List<BranchSummaryItem> branches;
  final DateTime serverTime;
}

@JsonSerializable(createToJson: false)
class MemberTimeLedger {
  const MemberTimeLedger({
    required this.id,
    required this.createdAt,
    this.kind = '',
    this.deltaMinutes = 0,
    this.balanceAfter = 0,
    this.transactionId,
    this.sessionId,
    this.note = '',
    this.userName = '',
  });

  factory MemberTimeLedger.fromJson(Map<String, dynamic> json) =>
      _$MemberTimeLedgerFromJson(json);

  final String id;
  final String kind;
  final int deltaMinutes;
  final int balanceAfter;
  final String? transactionId;
  final String? sessionId;
  final String note;
  final String userName;
  final DateTime createdAt;
}

@JsonSerializable(createToJson: false)
class MonthRecap {
  const MonthRecap({
    this.month = 0,
    this.label = '',
    this.revenue = 0,
    this.rental = 0,
    this.fnb = 0,
    this.discount = 0,
    this.transactions = 0,
    this.sessions = 0,
    this.playSeconds = 0,
    this.voided = 0,
    this.topups = 0,
    this.balanceUsed = 0,
    this.cashIn = 0,
    this.avgTicket = 0,
  });

  factory MonthRecap.fromJson(Map<String, dynamic> json) =>
      _$MonthRecapFromJson(json);

  final int month;
  final String label;
  final int revenue;
  final int rental;
  final int fnb;
  final int discount;
  final int transactions;
  final int sessions;
  final int playSeconds;
  final int voided;
  final int topups;
  final int balanceUsed;
  final int cashIn;
  final int avgTicket;
}

@JsonSerializable(createToJson: false)
class MonthlyRecap {
  const MonthlyRecap({
    required this.total,
    this.year = 0,
    this.months = const [],
  });

  factory MonthlyRecap.fromJson(Map<String, dynamic> json) =>
      _$MonthlyRecapFromJson(json);

  final int year;
  final List<MonthRecap> months;
  final MonthRecap total;
}

@JsonSerializable(createToJson: false)
class SyncLocalStatus {
  const SyncLocalStatus({
    this.enabled = false,
    this.cloudUrl = '',
    this.pending = 0,
    this.pushedTotal = 0,
    this.lastPushAt,
    this.lastError = '',
    this.lastErrorAt,
    this.online = false,
  });

  factory SyncLocalStatus.fromJson(Map<String, dynamic> json) =>
      _$SyncLocalStatusFromJson(json);

  final bool enabled;
  final String cloudUrl;
  final int pending;
  final int pushedTotal;
  final DateTime? lastPushAt;
  final String lastError;
  final DateTime? lastErrorAt;
  final bool online;
}

@JsonSerializable(createToJson: false)
class SyncCloudStatus {
  const SyncCloudStatus({
    this.linked = false,
    this.mirror = false,
    this.createdAt,
    this.createdBy = '',
    this.lastPushAt,
    this.lastIp = '',
    this.pushedTotal = 0,
  });

  factory SyncCloudStatus.fromJson(Map<String, dynamic> json) =>
      _$SyncCloudStatusFromJson(json);

  final bool linked;
  final bool mirror;
  final DateTime? createdAt;
  final String createdBy;
  final DateTime? lastPushAt;
  final String lastIp;
  final int pushedTotal;
}

@JsonSerializable(createToJson: false)
class SyncStatus {
  const SyncStatus({required this.local, required this.cloud});

  factory SyncStatus.fromJson(Map<String, dynamic> json) =>
      _$SyncStatusFromJson(json);

  final SyncLocalStatus local;
  final SyncCloudStatus cloud;
}
