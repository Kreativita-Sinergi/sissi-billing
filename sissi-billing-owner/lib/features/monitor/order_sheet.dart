import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Pesan F&B masuk ke tagihan sesi.
class OrderSheet extends ConsumerStatefulWidget {
  const OrderSheet(this.station, {super.key});
  final Station station;

  @override
  ConsumerState<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends ConsumerState<OrderSheet> {
  final _cart = <String, int>{};
  String? _category;
  String _search = '';
  bool _loading = false;

  Future<void> _submit(int count) async {
    final session = widget.station.session!;
    final actions = ref.read(monitorActionsProvider.notifier);
    setState(() => _loading = true);
    try {
      for (final e in [..._cart.entries]) {
        await actions.addOrder(session, e.key, e.value);
        // Yang sudah masuk tidak dikirim dua kali bila berikutnya gagal.
        _cart.remove(e.key);
      }
      Toast.success(
        '$count item ditambahkan',
        'Masuk ke tagihan ${widget.station.name}.',
      );
    } on ApiException catch (e) {
      Toast.error('Gagal menambah pesanan', e.message);
    }
    await actions.afterOrders(session);
    if (!mounted) return;
    setState(() => _loading = false);
    if (_cart.isEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final active = (products.value ?? const <Product>[])
        .where((p) => p.isActive)
        .toList();
    final q = _search.trim().toLowerCase();
    final visible = active.where(
      (p) =>
          (_category == null || p.category == _category) &&
          p.name.toLowerCase().contains(q),
    );
    final count = _cart.values.fold(0, (a, n) => a + n);
    final total = active.fold(0, (a, p) => a + p.price * (_cart[p.id] ?? 0));

    return PopScope(
      canPop: !_loading,
      child: AppSheet(
        title: 'Pesanan untuk ${widget.station.name}',
        subtitle: 'Masuk ke tagihan sesi dan dibayar bersama sewa',
        icon: Icons.local_cafe_outlined,
        closable: !_loading,
        actions: [
          AppButton(
            count == 0
                ? 'Pilih produk'
                : 'Tambahkan $count item · ${Fmt.rupiah(total)}',
            loading: _loading,
            onPressed: count == 0 ? null : () => _submit(count),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            AppInput(
              icon: Icons.search_rounded,
              hint: 'Cari menu…',
              onChanged: (v) => setState(() => _search = v),
            ),
            ChipRow(
              children: [
                for (final c in <String?>{
                  null,
                  ...active.map((p) => p.category),
                })
                  ChoiceTag(
                    c ?? 'Semua',
                    selected: _category == c,
                    onTap: () => setState(() => _category = c),
                  ),
              ],
            ),
            AsyncView(
              value: products,
              onRetry: () => ref.invalidate(productsProvider),
              builder: (_) => visible.isEmpty
                  ? const EmptyState(
                      title: 'Produk tidak ditemukan',
                      icon: Icons.local_cafe_outlined,
                    )
                  : Column(
                      children: [
                        for (final (i, p) in visible.indexed) ...[
                          if (i > 0) const Divider(),
                          _ProductRow(
                            p,
                            qty: _cart[p.id] ?? 0,
                            onChanged: (n) => setState(
                              () =>
                                  n <= 0 ? _cart.remove(p.id) : _cart[p.id] = n,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.p, {required this.qty, required this.onChanged});
  final Product p;
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final stock = p.stock;
    final soldOut = stock != null && stock <= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: AppText.bold),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      Fmt.rupiah(p.price),
                      style: AppText.sub.copyWith(color: AppColors.primaryDark),
                    ),
                    if (stock != null)
                      Pill(
                        soldOut ? 'Habis' : 'Stok $stock',
                        tone: soldOut
                            ? Tone.danger
                            : stock <= 5
                            ? Tone.warning
                            : Tone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (!soldOut)
            QtyStepper(value: qty, max: stock ?? 999, onChanged: onChanged),
        ],
      ),
    );
  }
}
