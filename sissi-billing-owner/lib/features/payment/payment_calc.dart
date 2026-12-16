/// Hitungan tagihan di dialog bayar. Server tetap yang menentukan angka final.
class PaymentCalc {
  PaymentCalc({
    required this.subtotal,
    required this.discount,
    required this.taxPercent,
    required int availablePoints,
    required int wantedPoints,
    required int pointValue,
  }) {
    final room = (subtotal - discount).clamp(0, subtotal);
    final useful = pointValue > 0 ? (room / pointValue).ceil() : 0;
    maxPoints = availablePoints < useful ? availablePoints : useful;
    points = wantedPoints < maxPoints ? wantedPoints : maxPoints;
    final value = points * pointValue;
    pointsDiscount = value < room ? value : room;
    final after = room - pointsDiscount;
    tax = (after * taxPercent / 100).round();
    total = after + tax;
  }

  final int subtotal;
  final int discount;
  final double taxPercent;

  /// Poin terbanyak yang masih ada gunanya untuk tagihan ini.
  late final int maxPoints;
  late final int points;
  late final int pointsDiscount;
  late final int tax;
  late final int total;

  /// Uang pas + pembulatan ke pecahan umum, untuk tombol nominal cepat.
  List<int> get quickCash => (<int>{
    total,
    for (final step in const [5000, 10000, 20000, 50000, 100000])
      (total / step).ceil() * step,
  }.where((v) => v >= total && v > 0).toList()..sort()).take(5).toList();
}
