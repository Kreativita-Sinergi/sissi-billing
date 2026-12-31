import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/features/catalog/product_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

const _all = 'Semua';

/// Menu yang bisa dipesan pemain dari TV maupun dijual di kasir.
class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  String category = _all;
  String search = '';
  bool lowOnly = false;

  void edit([Product? p]) =>
      showSheet<void>(context, (_) => ProductSheet(product: p));

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    return AsyncView(
      value: ref.watch(productsProvider),
      onRetry: () => ref.invalidate(productsProvider),
      builder: (products) {
        final counts = <String, int>{_all: products.length};
        for (final p in products) {
          counts.update(p.category, (n) => n + 1, ifAbsent: () => 1);
        }
        // Kategori terpilih bisa hilang setelah produk terakhirnya dihapus.
        final cat = counts.containsKey(category) ? category : _all;
        final low = products.where(isLowStock).length;
        final sold = products.fold(0, (a, p) => a + p.soldToday);
        final q = search.trim().toLowerCase();
        final visible = [
          for (final p in products)
            if ((cat == _all || p.category == cat) &&
                p.name.toLowerCase().contains(q) &&
                (!lowOnly || isLowStock(p)))
              p,
        ];
        return PageBody(
          onRefresh: () => ref.refresh(productsProvider.future),
          children: [
            SplitRow(
              gap: 12,
              flex: const [2, 1],
              stretch: true,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Jumlah produk',
                          value: Fmt.number(products.length),
                          icon: Icons.local_cafe_outlined,
                          hint:
                              '${products.where((p) => p.isActive).length} aktif di menu',
                        ),
                      ),
                      Expanded(
                        child: StatCard(
                          label: 'Terjual hari ini',
                          value: '${Fmt.number(sold)} item',
                          icon: Icons.shopping_bag_outlined,
                          tone: Tone.success,
                        ),
                      ),
                    ],
                  ),
                ),
                StatCard(
                  label: 'Stok menipis (≤5)',
                  value: '$low produk',
                  icon: Icons.warning_amber_rounded,
                  tone: low > 0 ? Tone.danger : Tone.neutral,
                  hint: low == 0
                      ? 'Semua stok aman'
                      : lowOnly
                      ? 'Menampilkan stok menipis · ketuk untuk semua'
                      : 'Ketuk untuk lihat produknya',
                  onTap: low == 0 && !lowOnly
                      ? null
                      : () => setState(() => lowOnly = !lowOnly),
                ),
              ],
            ),
            SplitRow(
              gap: 12,
              reverse: true,
              flex: [if (owner) 1, 3],
              children: [
                if (owner)
                  AppButton(
                    'Tambah produk',
                    icon: Icons.add_rounded,
                    expand: true,
                    onPressed: edit,
                  ),
                AppInput(
                  icon: Icons.search_rounded,
                  hint: 'Cari produk…',
                  onChanged: (v) => setState(() => search = v),
                ),
              ],
            ),
            ChipRow(
              children: [
                if (lowOnly)
                  ChoiceTag(
                    'Stok menipis',
                    icon: Icons.close_rounded,
                    selected: true,
                    onTap: () => setState(() => lowOnly = false),
                  ),
                for (final e in counts.entries)
                  ChoiceTag(
                    '${e.key.isEmpty ? 'Lainnya' : e.key} ${e.value}',
                    selected: e.key == cat,
                    onTap: () => setState(() => category = e.key),
                  ),
              ],
            ),
            if (visible.isEmpty)
              AppCard(
                child: EmptyState(
                  icon: Icons.local_cafe_outlined,
                  title: 'Produk tidak ditemukan',
                  message: products.isEmpty && owner
                      ? 'Tambahkan menu makanan & minuman pertama.'
                      : 'Coba kata kunci atau kategori lain.',
                ),
              )
            else
              ResponsiveGrid(
                equalHeight: true,
                gap: 10,
                children: [
                  for (final p in visible)
                    _ProductCard(p, onTap: owner ? () => edit(p) : null),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.p, {this.onTap});
  final Product p;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (stock, tone) = switch (p.stock) {
      null => ('Stok bebas', Tone.info),
      <= 0 => ('Habis', Tone.danger),
      <= 5 => ('Stok ${p.stock}', Tone.warning),
      _ => ('Stok ${p.stock}', Tone.success),
    };
    return Opacity(
      opacity: p.isActive ? 1 : .6,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            IconTile(switch (p.category) {
              'Minuman' => Icons.local_drink_outlined,
              'Snack' => Icons.cookie_outlined,
              'Lainnya' => Icons.inventory_2_outlined,
              _ => Icons.ramen_dining_outlined,
            }, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title,
                  ),
                  Text(
                    Fmt.rupiah(p.price),
                    style: AppText.money.copyWith(color: AppColors.primaryDark),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(p.category.isEmpty ? 'Lainnya' : p.category),
                      Pill(stock, tone: tone),
                      if (p.soldToday > 0)
                        Pill('${p.soldToday} terjual', tone: Tone.purple),
                      if (!p.isActive) const Pill('Nonaktif'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
