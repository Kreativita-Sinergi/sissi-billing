import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

part 'device_state.freezed.dart';
part 'device_state.g.dart';

/// Status stasiun dari server.
abstract final class StationStatus {
  static const idle = 'idle';
  static const running = 'running';
  static const paused = 'paused';
  static const ended = 'ended';
  static const maintenance = 'maintenance';
}

abstract final class BillingMode {
  static const open = 'open';
  static const package = 'package';
}

/// `DeviceStateResponse` — semua yang perlu ditampilkan layar TV.
@freezed
abstract class DeviceState with _$DeviceState {
  const factory DeviceState({
    @Default('') String deviceId,
    @Default('') String deviceName,
    @Default(false) bool paired,
    String? pairCode,
    @Default('') String businessName,
    @Default('') String idleMessage,
    @Default(5) int warnBeforeMinutes,

    /// Input HDMI pilihan kasir untuk "Mulai Main"; kosong = HDMI pertama.
    @Default('') String hdmiInputId,

    /// Cara memindahkan TV bila aplikasi ini berjalan di STB / TV box.
    @Default(TvControl()) TvControl tvControl,
    Station? station,
    @Default(<RentalPackage>[]) List<RentalPackage> packages,
    @Default(<Product>[]) List<Product> products,

    /// Background layar pilihan rental.
    @Default(TvBackground()) TvBackground tvBackground,
    required DateTime serverTime,

    /// Zona waktu server (menit dari UTC), dibaca dari string `server_time`.
    /// Dipakai agar jam di layar mengikuti jam kasir, bukan zona waktu TV.
    @JsonKey(readValue: readUtcOffsetMinutes, includeToJson: false)
    int? serverUtcOffsetMinutes,
  }) = _DeviceState;

  factory DeviceState.fromJson(Map<String, dynamic> json) =>
      _$DeviceStateFromJson(json);
}

/// Ambil offset `+07:00` / `Z` dari `server_time` mentah.
Object? readUtcOffsetMinutes(Map<dynamic, dynamic> json, String _) {
  final raw = json['server_time'];
  if (raw is! String) return null;
  return parseUtcOffsetMinutes(raw);
}

int? parseUtcOffsetMinutes(String iso) {
  if (iso.endsWith('Z') || iso.endsWith('z')) return 0;
  final match = RegExp(r'([+-])(\d{2}):?(\d{2})$').firstMatch(iso);
  if (match == null) return null;
  final minutes = int.parse(match.group(2)!) * 60 + int.parse(match.group(3)!);
  return match.group(1) == '-' ? -minutes : minutes;
}

/// `DeviceTvBackground` — background layar TV pilihan rental.
@freezed
abstract class TvBackground with _$TvBackground {
  const factory TvBackground({
    /// '' = animasi bawaan, id gambar bawaan (`assets/backgrounds/<id>.jpg`),
    /// atau [TvBackground.custom] = gambar upload rental.
    @Default('') String id,

    /// Persen lapisan gelap di atas gambar (0–80).
    @Default(35) int dim,

    /// Versi gambar upload; berubah setiap gambarnya diganti.
    @Default(0) int imageVersion,
  }) = _TvBackground;

  const TvBackground._();

  factory TvBackground.fromJson(Map<String, dynamic> json) =>
      _$TvBackgroundFromJson(json);

  static const custom = 'custom';

  /// Gambar bawaan yang ada di aplikasi ini. Id lain (dari server yang lebih
  /// baru) tampil sebagai animasi bawaan.
  static const presets = {
    'nebula',
    'retro',
    'senja',
    'samudra',
    'pegunungan',
    'kota',
    'karbon',
    'aurora',
  };

  bool get isCustom => id == custom && imageVersion > 0;

  /// Aset gambar bawaan, atau null bila bukan gambar bawaan yang dikenal.
  String? get presetAsset =>
      presets.contains(id) ? 'assets/backgrounds/$id.jpg' : null;
}

@freezed
abstract class Station with _$Station {
  const factory Station({
    @Default('') String id,
    @Default('') String code,
    @Default('') String name,
    @Default('') String consoleType,
    @Default('') String ratePlanName,

    /// Harga yang berlaku sekarang (setelah happy hour / tarif malam).
    @Default(0) int pricePerHour,
    @Default(0) int basePricePerHour,
    @Default('') String activeRateName,
    BookingBrief? nextBooking,
    @Default(StationStatus.idle) String status,
    @Default('') String note,
    DeviceBrief? device,
    Session? session,
    DateTime? serverTime,
  }) = _Station;

  factory Station.fromJson(Map<String, dynamic> json) =>
      _$StationFromJson(json);
}

/// Booking berikutnya di stasiun ini (≤ 24 jam).
@freezed
abstract class BookingBrief with _$BookingBrief {
  const factory BookingBrief({
    @Default('') String customerName,
    required DateTime startAt,
    required DateTime endAt,
  }) = _BookingBrief;

  factory BookingBrief.fromJson(Map<String, dynamic> json) =>
      _$BookingBriefFromJson(json);
}

@freezed
abstract class DeviceBrief with _$DeviceBrief {
  const factory DeviceBrief({
    @Default('') String id,
    @Default('') String name,
    @Default(false) bool online,
  }) = _DeviceBrief;

  factory DeviceBrief.fromJson(Map<String, dynamic> json) =>
      _$DeviceBriefFromJson(json);
}

/// `SessionResponse` — potret sesi pada `server_time`.
@freezed
abstract class Session with _$Session {
  const factory Session({
    @Default('') String id,
    @Default('') String number,
    @Default(BillingMode.open) String billingMode,
    @Default(StationStatus.running) String status,
    @Default('') String customerName,
    @Default('') String packageName,
    @Default(0) int pricePerHour,
    @Default(0) int currentPricePerHour,
    @Default('') String activeRateName,
    @Default(0) int minMinutes,
    @Default(1) int roundingMinutes,
    @Default(0) int bookedMinutes,
    required DateTime startedAt,
    DateTime? endsAt,
    DateTime? endedAt,
    DateTime? pausedAt,
    @Default(0) int playedSeconds,
    int? remainingSeconds,
    @Default(0) int rentalAmount,
    @Default(0) int fnbAmount,
    @Default(0) int totalAmount,

    /// Dibayar di muka di kasir; [amountDue] = kekurangan yang belum dibayar.
    @Default(false) bool prepaid,
    int? amountDue,
    @Default('') String note,
    @Default(<SessionOrder>[]) List<SessionOrder> orders,
    required DateTime serverTime,
  }) = _Session;

  const Session._();

  factory Session.fromJson(Map<String, dynamic> json) =>
      _$SessionFromJson(json);

  bool get isPackage => billingMode == BillingMode.package;

  /// Sudah lunas dibayar di muka: saat waktu habis tidak perlu ke kasir.
  bool get settled => prepaid && (amountDue ?? 0) == 0;

  /// Nama sewa paket untuk layar. Setelah "Tambah waktu", nama paket awal
  /// ("1 Jam") tidak lagi cocok dengan durasinya, jadi yang tampil total
  /// durasinya ("2 jam").
  String rentalLabel(List<RentalPackage> packages) {
    if (packageName.isEmpty) return formatMinutes(bookedMinutes);
    final pkg = packages.where((p) => p.name == packageName).firstOrNull;
    if (pkg == null ||
        pkg.durationMinutes == 0 ||
        pkg.durationMinutes == bookedMinutes) {
      return packageName;
    }
    return formatMinutes(bookedMinutes);
  }
}

@freezed
abstract class SessionOrder with _$SessionOrder {
  const factory SessionOrder({
    @Default('') String id,
    @Default('') String productId,
    @Default('') String productName,
    @Default(0) int price,
    @Default(0) int qty,
    @Default(0) int subtotal,
  }) = _SessionOrder;

  factory SessionOrder.fromJson(Map<String, dynamic> json) =>
      _$SessionOrderFromJson(json);
}

/// `PackageResponse`.
@freezed
abstract class RentalPackage with _$RentalPackage {
  const factory RentalPackage({
    @Default('') String id,
    @Default('') String name,
    @Default('') String consoleType,
    @Default(0) int durationMinutes,
    @Default(0) int price,
    @Default(true) bool isActive,
  }) = _RentalPackage;

  factory RentalPackage.fromJson(Map<String, dynamic> json) =>
      _$RentalPackageFromJson(json);
}

/// `ProductResponse` (menu F&B).
@freezed
abstract class Product with _$Product {
  const factory Product({
    @Default('') String id,
    @Default('') String name,
    @Default('') String category,
    @Default(0) int price,
    int? stock,
    @Default(true) bool isActive,
  }) = _Product;

  const Product._();

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);

  /// `stock == null` berarti stok tidak dilacak.
  bool get soldOut => stock != null && stock! <= 0;
}
