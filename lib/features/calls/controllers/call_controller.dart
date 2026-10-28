import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/network/api_exception.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/alerts/models/alert_models.dart';
import 'package:sissi_billing_tv/features/calls/models/order_message.dart';
import 'package:sissi_billing_tv/features/device/models/device_api_models.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/services/device_service.dart';

part 'call_controller.g.dart';

/// Panggilan ke kasir. State = sedang mengirim.
@Riverpod(keepAlive: true)
class CallController extends _$CallController {
  @override
  bool build() => false;

  Future<bool> help() => _send(
    CallKind.help,
    'Pelanggan memanggil kasir',
    success: 'Kasir sudah dipanggil. Mohon tunggu sebentar.',
  );

  Future<bool> order(List<CartLine> lines) {
    final message = buildOrderMessage(lines);
    if (message.isEmpty) return Future.value(false);
    return _send(
      CallKind.order,
      message,
      items: [
        for (final l in lines)
          if (l.qty > 0) CallItem(productId: l.product.id, qty: l.qty),
      ],
      success: 'Pesanan terkirim ke kasir.',
    );
  }

  Future<bool> extend(RentalPackage package) => _send(
    CallKind.extend,
    buildExtendMessage(package),
    packageId: package.id,
    success: 'Permintaan tambah waktu terkirim.',
  );

  Future<bool> _send(
    CallKind kind,
    String message, {
    required String success,
    List<CallItem> items = const [],
    String? packageId,
  }) async {
    if (state) return false;
    state = true;
    final alerts = ref.read(alertsControllerProvider.notifier);
    try {
      await ref
          .read(deviceServiceProvider)
          .sendCall(kind, message, items: items, packageId: packageId);
      alerts.toast(success, tone: ToastTone.success);
      return true;
    } on ApiException catch (e) {
      alerts.toast(
        e.isNetwork ? 'Gagal mengirim — koneksi ke kasir terputus.' : e.message,
        tone: ToastTone.error,
      );
      return false;
    } finally {
      state = false;
    }
  }
}

/// Keranjang "Pesan Makanan": productId → qty.
@riverpod
class OrderCart extends _$OrderCart {
  @override
  Map<String, int> build() => const {};

  void add(Product product) {
    if (product.soldOut) return;
    final qty = (state[product.id] ?? 0) + 1;
    if (product.stock != null && qty > product.stock!) return;
    state = {...state, product.id: qty};
  }

  void remove(Product product) {
    final qty = (state[product.id] ?? 0) - 1;
    final next = {...state};
    if (qty <= 0) {
      next.remove(product.id);
    } else {
      next[product.id] = qty;
    }
    state = next;
  }

  void clear() => state = const {};

  List<CartLine> lines(List<Product> products) => [
    for (final p in products)
      if ((state[p.id] ?? 0) > 0) CartLine(p, state[p.id]!),
  ];
}
