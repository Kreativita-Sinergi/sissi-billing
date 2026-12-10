import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/calls/views/widgets/tv_dialog_frame.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_focusable.dart';

/// Menu F&B: kategori (kiri) → produk (tengah, OK = +1) → keranjang (kanan,
/// OK pada baris = −1) → "Kirim Pesanan".
Future<void> showOrderMenu(BuildContext context, List<Product> products) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.75),
    builder: (_) => _OrderMenuDialog(products: products),
  );
}

class _OrderMenuDialog extends ConsumerStatefulWidget {
  const _OrderMenuDialog({required this.products});
  final List<Product> products;

  @override
  ConsumerState<_OrderMenuDialog> createState() => _OrderMenuDialogState();
}

class _OrderMenuDialogState extends ConsumerState<_OrderMenuDialog> {
  late final Map<String, List<Product>> _byCategory = _group(widget.products);
  late String _category = _byCategory.keys.first;

  static Map<String, List<Product>> _group(List<Product> products) {
    final map = <String, List<Product>>{};
    for (final p in products.where((p) => p.isActive)) {
      final c = p.category.trim().isEmpty ? 'Lainnya' : p.category.trim();
      map.putIfAbsent(c, () => []).add(p);
    }
    return map.isEmpty ? {'Menu': const []} : map;
  }

  Future<void> _submit() async {
    final cart = ref.read(orderCartProvider.notifier);
    final lines = cart.lines(widget.products);
    if (lines.isEmpty) return;
    final ok = await ref.read(callControllerProvider.notifier).order(lines);
    if (ok && mounted) {
      cart.clear();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(orderCartProvider);
    final lines = ref.read(orderCartProvider.notifier).lines(widget.products);
    final total = lines.fold<int>(0, (sum, l) => sum + l.subtotal);
    final sending = ref.watch(callControllerProvider);
    final items = _byCategory[_category] ?? const <Product>[];

    return TvDialogFrame(
      icon: Icons.restaurant_menu_rounded,
      title: 'Pesan Makanan & Minuman',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 340,
            child: FocusTraversalGroup(
              child: ListView(
                clipBehavior: Clip.none,
                padding: const EdgeInsets.all(8),
                children: [
                  for (final (i, c) in _byCategory.keys.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _CategoryTab(
                        label: c,
                        count: _byCategory[c]!.length,
                        selected: c == _category,
                        autofocus: i == 0,
                        onFocused: () => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 32),
          Expanded(
            child: FocusTraversalGroup(
              child: items.isEmpty
                  ? const Center(
                      child: Text('Belum ada menu.', style: AppText.body),
                    )
                  : GridView.builder(
                      key: ValueKey(_category),
                      clipBehavior: Clip.none,
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 24,
                            crossAxisSpacing: 24,
                            childAspectRatio: 1.7,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, i) => _ProductCard(
                        product: items[i],
                        qty: cart[items[i].id] ?? 0,
                        onPressed: () =>
                            ref.read(orderCartProvider.notifier).add(items[i]),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 32),
          SizedBox(
            width: 460,
            child: FocusTraversalGroup(
              child: GlassCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('PESANAN', style: AppText.label),
                    if (lines.isNotEmpty)
                      Text(
                        'Pilih baris lalu OK untuk mengurangi',
                        style: AppText.body.copyWith(
                          fontSize: 20,
                          color: AppColors.textMuted,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: lines.isEmpty
                          ? const Center(
                              child: Text(
                                'Pilih menu lalu tekan OK\nuntuk menambah.',
                                textAlign: TextAlign.center,
                                style: AppText.body,
                              ),
                            )
                          : ListView(
                              clipBehavior: Clip.none,
                              padding: const EdgeInsets.all(6),
                              children: [
                                for (final l in lines)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _CartLineTile(
                                      name: l.product.name,
                                      qty: l.qty,
                                      subtotal: l.subtotal,
                                      onPressed: () => ref
                                          .read(orderCartProvider.notifier)
                                          .remove(l.product),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const Divider(
                      color: AppColors.outline,
                      thickness: 2,
                      height: 32,
                    ),
                    Row(
                      children: [
                        const Text('Total', style: AppText.bodyStrong),
                        const Spacer(),
                        Text(
                          formatRupiah(total),
                          style: AppText.title.copyWith(
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TvButton(
                      label: 'Kirim Pesanan',
                      icon: Icons.send_rounded,
                      primary: true,
                      expand: true,
                      busy: sending,
                      onPressed: lines.isEmpty ? null : _submit,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pesanan dikirim ke kasir; tagihan diperbarui setelah dikonfirmasi.',
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(fontSize: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onFocused,
    this.autofocus = false,
  });

  final String label;
  final int count;
  final bool selected;
  final bool autofocus;
  final VoidCallback onFocused;

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      radius: 20,
      onPressed: onFocused,
      onFocusChange: (f) {
        if (f) onFocused();
      },
      builder: (context, focused) => AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        color: selected
            ? AppColors.orange.withValues(alpha: focused ? 1 : 0.22)
            : AppColors.surface,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.titleSmall.copyWith(fontSize: 30),
              ),
            ),
            Text('$count', style: AppText.body),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.qty,
    required this.onPressed,
  });

  final Product product;
  final int qty;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final soldOut = product.soldOut;
    return TvFocusable(
      enabled: !soldOut,
      onPressed: onPressed,
      builder: (context, focused) => AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        padding: const EdgeInsets.all(24),
        color: focused ? AppColors.surfaceHigh : AppColors.surface,
        child: Opacity(
          opacity: soldOut ? 0.45 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(fontSize: 30),
                    ),
                  ),
                  AnimatedScale(
                    scale: qty > 0 ? 1 : 0,
                    duration: Motion.of(context, Motion.medium),
                    curve: Motion.emphasized,
                    child: Container(
                      margin: const EdgeInsets.only(left: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${qty}x',
                        style: AppText.bodyStrong.copyWith(fontSize: 24),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    formatRupiah(product.price),
                    style: AppText.money.copyWith(
                      fontSize: 30,
                      color: AppColors.orange,
                    ),
                  ),
                  const Spacer(),
                  if (soldOut)
                    Text(
                      'Habis',
                      style: AppText.bodyStrong.copyWith(
                        color: AppColors.ended,
                      ),
                    )
                  else if (focused)
                    const Icon(
                      Icons.add_circle_rounded,
                      color: AppColors.orange,
                      size: 40,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.name,
    required this.qty,
    required this.subtotal,
    required this.onPressed,
  });

  final String name;
  final int qty;
  final int subtotal;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      radius: 18,
      focusScale: 1.03,
      onPressed: onPressed,
      builder: (context, focused) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        color: focused ? AppColors.surfaceHigh : AppColors.bgRaised,
        child: Row(
          children: [
            Text(
              '${qty}x',
              style: AppText.bodyStrong.copyWith(color: AppColors.orange),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyStrong,
                  ),
                  Text(
                    formatRupiah(subtotal),
                    style: AppText.money.copyWith(
                      fontSize: 22,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            // Selalu terlihat supaya pemain tahu baris ini bisa dikurangi.
            Icon(
              Icons.remove_circle_rounded,
              color: focused ? AppColors.ended : AppColors.textMuted,
              size: focused ? 40 : 32,
            ),
          ],
        ),
      ),
    );
  }
}
