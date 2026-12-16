import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';

// Helper bersama halaman Stasiun & Tarif dan Produk F&B (padanan
// `features/catalog/catalog.ts` di web).

/// Kelas stasiun untuk tarif & paket: konsol lalu kelas PC warnet.
final consoleTypes = [...stationClasses['console']!, ...stationClasses['pc']!];
const productCategories = ['Makanan', 'Minuman', 'Snack', 'Lainnya'];
const dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

String hhmm(int minute) =>
    '${(minute ~/ 60 % 24).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

String ruleTimeLabel(RateRule r) =>
    '${hhmm(r.startMinute)}–${hhmm(r.endMinute)}';

String ruleDaysLabel(List<int> days) {
  final sorted = [...days]..sort();
  return switch (sorted.join()) {
    '1234567' => 'Setiap hari',
    '12345' => 'Senin–Jumat',
    '67' => 'Akhir pekan',
    _ => sorted.map((d) => dayNames[d - 1]).join(', '),
  };
}

/// Tagihan argo untuk [played] menit — sama dengan hitungan server
/// (dibulatkan ke Rp100 ke atas).
int simulateBill(int pricePerHour, int minMinutes, int rounding, int played) {
  final round = rounding.clamp(1, 60);
  final m = played > minMinutes ? played : minMinutes;
  final billed = (m / round).ceil() * round;
  return (pricePerHour * billed / 60 / 100).ceil() * 100;
}

/// Harga dibulatkan turun ke Rp500 (untuk preset tarif khusus).
int round500(num v) => v.round() ~/ 500 * 500;

/// Harga setara per jam sebuah paket.
int hourlyPrice(int price, int minutes) =>
    (price * 60 / (minutes < 1 ? 1 : minutes)).round();

bool isLowStock(Product p) => p.stock != null && p.stock! <= 5;
