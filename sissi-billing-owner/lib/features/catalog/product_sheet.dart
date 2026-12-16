import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Form produk F&B; [product] null = produk baru.
class ProductSheet extends ConsumerStatefulWidget {
  const ProductSheet({this.product, super.key});
  final Product? product;

  @override
  ConsumerState<ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends ConsumerState<ProductSheet>
    with CatalogForm<ProductSheet> {
  late final product = widget.product;
  late String name = product?.name ?? '';
  late String category = (product?.category ?? '').isEmpty
      ? 'Makanan'
      : product!.category;
  late int price = product?.price ?? 0;
  late bool trackStock = product == null || product!.stock != null;
  late String stock = '${product?.stock ?? ''}';
  late bool active = product?.isActive ?? true;

  // Kategori lama di luar daftar baku tetap bisa dipilih.
  late final categories = {...productCategories, category};

  @override
  void refreshData(ProviderContainer c) => c.invalidate(productsProvider);

  Future<void> save() async {
    if (name.trim().isEmpty) return fail('Nama produk wajib diisi.');
    final body = {
      'name': name.trim(),
      'category': category,
      'price': price,
      'stock': trackStock ? int.tryParse(stock) ?? 0 : null,
      'is_active': active,
    };
    await submit(
      (api) => product == null
          ? api.post('/products', body)
          : api.put('/products/${product!.id}', body),
      done: 'Produk disimpan',
    );
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: product == null ? 'Produk baru' : 'Ubah ${product!.name}',
    subtitle: product == null
        ? 'Tampil di menu TV dan kasir F&B.'
        : '${product!.soldToday} terjual hari ini',
    icon: Icons.local_cafe_outlined,
    closable: !saving,
    actions: formActions(
      editing: product != null,
      onSave: save,
      onRemove: () => remove(
        '/products/${product!.id}',
        title: 'Hapus produk?',
        message: 'Riwayat penjualan tetap tersimpan.',
        done: 'Produk dihapus',
      ),
    ),
    child: formBody([
      Field(
        label: 'Nama',
        child: AppInput(
          initial: name,
          autofocus: product == null,
          hint: 'Indomie Goreng',
          capitalization: TextCapitalization.words,
          onChanged: (v) => name = v,
        ),
      ),
      Field(
        label: 'Kategori',
        child: ChoiceWrap(
          value: category,
          options: {for (final c in categories) c: c},
          onChanged: (v) => setState(() => category = v),
        ),
      ),
      Field(
        label: 'Harga',
        child: MoneyInput(
          value: price,
          onChanged: (v) => setState(() => price = v),
        ),
      ),
      SwitchRow(
        title: 'Hitung stok',
        subtitle:
            'Matikan untuk menu yang dibuat sendiri (nasi goreng, es teh).',
        value: trackStock,
        onChanged: (v) => setState(() => trackStock = v),
      ),
      if (trackStock)
        Field(
          label: 'Stok saat ini',
          child: AppInput(
            initial: stock,
            hint: '0',
            digitsOnly: true,
            maxLength: 9,
            onChanged: (v) => stock = v,
          ),
        ),
      SwitchRow(
        title: 'Aktif · tampil di menu TV dan kasir',
        value: active,
        onChanged: (v) => setState(() => active = v),
      ),
    ]),
  );
}
