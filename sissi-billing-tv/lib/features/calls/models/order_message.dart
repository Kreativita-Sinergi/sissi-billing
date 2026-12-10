import 'package:sissi_billing_tv/core/config/app_config.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';

/// Satu baris pesanan di keranjang TV.
class CartLine {
  const CartLine(this.product, this.qty);
  final Product product;
  final int qty;
  int get subtotal => product.price * qty;
}

/// `2x Indomie Goreng, 1x Es Teh Manis` — dipotong agar muat batas server.
String buildOrderMessage(List<CartLine> lines) {
  final text = lines
      .where((l) => l.qty > 0)
      .map((l) => '${l.qty}x ${l.product.name}')
      .join(', ');
  return clampCallMessage(text);
}

/// `Tambah waktu: 1 Jam (Rp 8.000)`.
String buildExtendMessage(RentalPackage package) => clampCallMessage(
  'Tambah waktu: ${package.name} (${formatRupiah(package.price)})',
);

String clampCallMessage(String text) {
  const max = AppConfig.callMessageMax;
  if (text.length <= max) return text;
  return '${text.substring(0, max - 1)}…';
}

/// Paket yang berlaku untuk konsol stasiun ini (kosong = semua konsol).
List<RentalPackage> packagesFor(
  List<RentalPackage> packages,
  String consoleType,
) {
  return packages
      .where(
        (p) =>
            p.isActive &&
            (p.consoleType.isEmpty ||
                consoleType.isEmpty ||
                p.consoleType.toLowerCase() == consoleType.toLowerCase()),
      )
      .toList()
    ..sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));
}
