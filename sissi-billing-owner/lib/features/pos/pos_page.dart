import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/features/pos/product_tile.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

typedef _Entry = ({Product product, int qty});

/// Kasir F&B: jual makanan & minuman ke pembeli yang tidak sedang main
/// (pesanan untuk pemain dimasukkan lewat Monitor).
class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  static const _all = 'Semua';

  /// Id produk → jumlah. Dipakai bersama halaman & lembar pesanan.
  final _cart = ValueNotifier<Map<String, int>>(const {});
  final _search = TextEditingController();
  String _customer = '';

  /// Nomor penjualan; mengosongkan isian nama di panel setelah dibayar.
  int _sale = 0;
  String _category = _all;

  @override
  void dispose() {
    _cart.dispose();
    _search.dispose();
    super.dispose();
  }

  void _setQty(String id, int qty) => _cart.value = qty <= 0
      ? ({..._cart.value}..remove(id))
      : {..._cart.value, id: qty};

  List<_Entry> _entries(List<Product> products, Map<String, int> cart) => [
    for (final e in cart.entries)
      for (final p in products)
        if (p.id == e.key) (product: p, qty: e.value),
  ];

  Future<void> _pay(List<_Entry> entries) async {
    final api = ref.read(apiProvider);
    final customer = _customer.trim();
    final trx = await showPayment(
      context,
      title: 'Bayar pesanan F&B',
      subtitle: customer.isEmpty ? 'Pembeli umum' : customer,
      lines: [
        for (final e in entries)
          (
            label: '${e.qty}× ${e.product.name}',
            amount: e.product.price * e.qty,
            caption: '@ ${Fmt.rupiah(e.product.price)}',
          ),
      ],
      onPay: (i) async {
        final data = await api.post('/transactions/sale', {
          'items': [
            for (final e in entries) {'product_id': e.product.id, 'qty': e.qty},
          ],
          'customer_name': customer,
          'discount': i.discount,
          'payment_method': i.method,
          'paid': i.paid,
          'member_id': ?i.memberId,
          if (i.redeemPoints > 0) 'redeem_points': i.redeemPoints,
        });
        if (mounted) {
          // Produk, shift & member disegarkan lembar pembayaran.
          ref.read(refreshSignal('transactions').notifier).bump();
          ref.read(refreshSignal('dashboard').notifier).bump();
        }
        return Transaction.fromJson((data as Map).cast());
      },
    );
    if (trx == null) return;
    Toast.success('Penjualan ${Fmt.rupiah(trx.total)} tersimpan', trx.number);
    if (!mounted) return;
    _cart.value = const {};
    setState(() {
      _customer = '';
      _sale++;
    });
  }

  Future<void> _openCart(List<Product> products) async {
    final pay = await showSheet<bool>(
      context,
      (_) => ValueListenableBuilder(
        valueListenable: _cart,
        builder: (_, cart, _) => _CartSheet(
          entries: _entries(products, cart),
          customer: _customer,
          onCustomer: (v) => _customer = v,
          onQty: _setQty,
          onClear: () => _cart.value = const {},
        ),
      ),
    );
    if ((pay ?? false) && mounted) await _pay(_entries(products, _cart.value));
  }

  @override
  Widget build(BuildContext context) => AsyncView(
    value: ref.watch(productsProvider),
    onRetry: () => ref.invalidate(productsProvider),
    builder: (all) {
      final products = all.where((p) => p.isActive).toList();
      final categories = {_all, for (final p in products) p.category};
      final query = _search.text.trim().toLowerCase();
      final visible = products
          .where(
            (p) =>
                (_category == _all || p.category == _category) &&
                p.name.toLowerCase().contains(query),
          )
          .toList();
      return ValueListenableBuilder(
        valueListenable: _cart,
        builder: (context, cart, _) {
          final entries = _entries(products, cart);
          return LayoutBuilder(
            builder: (_, c) {
              // Tablet mendatar: pesanan selalu terlihat di kanan.
              final wide = c.maxWidth >= 820;
              final menu = Column(
                children: [
                  Expanded(
                    child: PageBody(
                      onRefresh: () => ref.refresh(productsProvider.future),
                      children: [
                        AppInput(
                          controller: _search,
                          icon: Icons.search_rounded,
                          hint: 'Cari menu…',
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() {}),
                          suffix: query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () => setState(_search.clear),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  tooltip: 'Hapus pencarian',
                                ),
                        ),
                        ChipRow(
                          children: [
                            for (final c in categories)
                              ChoiceTag(
                                c.isEmpty ? 'Lainnya' : c,
                                selected: c == _category,
                                onTap: () => setState(() => _category = c),
                              ),
                          ],
                        ),
                        if (visible.isEmpty)
                          EmptyState(
                            icon: Icons.local_cafe_outlined,
                            title: 'Produk tidak ditemukan',
                            message: products.isEmpty
                                ? 'Belum ada produk aktif. Tambahkan di menu Produk F&B.'
                                : 'Coba kata kunci atau kategori lain.',
                          )
                        else
                          ResponsiveGrid(
                            minWidth: 145,
                            gap: 10,
                            children: [
                              for (final p in visible)
                                ProductTile(
                                  p,
                                  qty: cart[p.id] ?? 0,
                                  onChanged: (q) => _setQty(p.id, q),
                                ),
                            ],
                          ),
                        const Text(
                          'Untuk pemain, tambahkan lewat Monitor agar masuk tagihan sesi.',
                          style: AppText.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (!wide && entries.isNotEmpty)
                    _CartBar(
                      entries: entries,
                      onOpen: () => _openCart(products),
                      onPay: () => _pay(entries),
                    ),
                ],
              );
              if (!wide) return menu;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: menu),
                  _CartPanel(
                    key: ValueKey(_sale),
                    entries: entries,
                    customer: _customer,
                    onCustomer: (v) => _customer = v,
                    onQty: _setQty,
                    onClear: () => _cart.value = const {},
                    onPay: () => _pay(entries),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

int _total(List<_Entry> entries) =>
    entries.fold(0, (s, e) => s + e.product.price * e.qty);
int _count(List<_Entry> entries) => entries.fold(0, (s, e) => s + e.qty);

/// Bilah di atas menu bawah: ketuk untuk melihat pesanan, atau langsung bayar.
class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.entries,
    required this.onOpen,
    required this.onPay,
  });
  final List<_Entry> entries;
  final VoidCallback onOpen;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: InkWell(
      onTap: onOpen,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          '${_count(entries)} item · lihat pesanan',
                          style: AppText.sub,
                        ),
                      ),
                      const Icon(
                        Icons.expand_less_rounded,
                        size: 18,
                        color: AppColors.sub,
                      ),
                    ],
                  ),
                  Text(
                    Fmt.rupiah(_total(entries)),
                    style: AppText.moneyBig.copyWith(
                      fontSize: 20,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppButton(
              'Bayar',
              icon: Icons.account_balance_wallet_outlined,
              onPressed: onPay,
            ),
          ],
        ),
      ),
    ),
  );
}

class _CartSheet extends StatelessWidget {
  const _CartSheet({
    required this.entries,
    required this.customer,
    required this.onCustomer,
    required this.onQty,
    required this.onClear,
  });
  final List<_Entry> entries;
  final String customer;
  final ValueChanged<String> onCustomer;
  final void Function(String id, int qty) onQty;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Pesanan',
    subtitle: '${_count(entries)} item',
    icon: Icons.shopping_bag_outlined,
    actions: [
      AppButton(
        'Bayar ${Fmt.rupiah(_total(entries))}',
        onPressed: entries.isEmpty ? null : () => Navigator.pop(context, true),
      ),
    ],
    child: _CartItems(
      entries: entries,
      customer: customer,
      onCustomer: onCustomer,
      onQty: onQty,
      onClear: onClear,
    ),
  );
}

/// Kolom pesanan di kanan daftar menu (tablet mendatar).
class _CartPanel extends StatelessWidget {
  const _CartPanel({
    required this.entries,
    required this.customer,
    required this.onCustomer,
    required this.onQty,
    required this.onClear,
    required this.onPay,
    super.key,
  });
  final List<_Entry> entries;
  final String customer;
  final ValueChanged<String> onCustomer;
  final void Function(String id, int qty) onQty;
  final VoidCallback onClear;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) => Container(
    width: 340,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(left: BorderSide(color: AppColors.line)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(
            children: [
              const Expanded(child: Text('Pesanan', style: AppText.h2)),
              Text('${_count(entries)} item', style: AppText.sub),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _CartItems(
              entries: entries,
              customer: customer,
              onCustomer: onCustomer,
              onQty: onQty,
              onClear: onClear,
            ),
          ),
        ),
        const Divider(),
        SafeArea(
          top: false,
          left: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                InfoRow(
                  'Total',
                  Fmt.rupiah(_total(entries)),
                  bold: true,
                  valueSize: 20,
                ),
                AppButton(
                  'Bayar',
                  icon: Icons.account_balance_wallet_outlined,
                  expand: true,
                  onPressed: entries.isEmpty ? null : onPay,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Nama pembeli + daftar item; dipakai lembar pesanan (HP) & panel (tablet).
class _CartItems extends StatelessWidget {
  const _CartItems({
    required this.entries,
    required this.customer,
    required this.onCustomer,
    required this.onQty,
    required this.onClear,
  });
  final List<_Entry> entries;
  final String customer;
  final ValueChanged<String> onCustomer;
  final void Function(String id, int qty) onQty;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppInput(
        initial: customer,
        icon: Icons.person_outline_rounded,
        hint: 'Nama pembeli (opsional)',
        maxLength: 60,
        capitalization: TextCapitalization.words,
        onChanged: onCustomer,
      ),
      const SizedBox(height: 8),
      if (entries.isEmpty)
        const EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Belum ada item',
          message: 'Ketuk produk untuk menambahkan.',
        ),
      for (final (:product, :qty) in entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: AppText.bold),
                    Text(
                      '${Fmt.rupiah(product.price * qty)} · @ ${Fmt.rupiah(product.price)}',
                      style: AppText.caption.copyWith(color: AppColors.sub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              QtyStepper(
                value: qty,
                max: product.stock ?? 999,
                onChanged: (v) => onQty(product.id, v),
              ),
            ],
          ),
        ),
      if (entries.isNotEmpty)
        AppButton(
          'Kosongkan',
          icon: Icons.delete_outline_rounded,
          kind: ButtonKind.ghost,
          small: true,
          onPressed: onClear,
        ),
    ],
  );
}
