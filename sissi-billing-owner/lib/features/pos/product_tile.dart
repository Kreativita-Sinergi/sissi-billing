import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

IconData _categoryIcon(String category) => switch (category) {
  'Minuman' => Icons.local_cafe_outlined,
  'Snack' => Icons.cookie_outlined,
  'Lainnya' => Icons.inventory_2_outlined,
  _ => Icons.ramen_dining_outlined,
};

/// Ubin produk: ketuk = tambah satu, tombol −/+ muncul setelah dipilih.
class ProductTile extends StatelessWidget {
  const ProductTile(
    this.product, {
    required this.qty,
    required this.onChanged,
    super.key,
  });
  final Product product;
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final stock = product.stock;
    final soldOut = stock != null && stock <= 0;
    final max = stock ?? 999;
    return Opacity(
      opacity: soldOut ? .45 : 1,
      child: AppCard(
        padding: const EdgeInsets.all(12),
        color: qty > 0 ? AppColors.primaryLight : Colors.white,
        borderColor: qty > 0 ? AppColors.primary : AppColors.line,
        onTap: soldOut || qty >= max ? null : () => onChanged(qty + 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconTile(
                  _categoryIcon(product.category),
                  tone: qty > 0 ? Tone.primary : Tone.neutral,
                  size: 34,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: stock == null
                        ? null
                        : Pill(
                            soldOut ? 'Habis' : 'Stok $stock',
                            tone: soldOut
                                ? Tone.danger
                                : stock <= 5
                                ? Tone.warning
                                : Tone.neutral,
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bold,
            ),
            Text(Fmt.rupiah(product.price), style: AppText.sub),
            if (qty > 0) ...[
              const SizedBox(height: 8),
              Center(
                child: QtyStepper(value: qty, max: max, onChanged: onChanged),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
