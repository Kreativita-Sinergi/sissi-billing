import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Waktu main prabayar, bisa dengan bonus F&B; [package] null = paket baru.
class PackageSheet extends ConsumerStatefulWidget {
  const PackageSheet({this.package, super.key});
  final RentalPackage? package;

  @override
  ConsumerState<PackageSheet> createState() => _PackageSheetState();
}

class _PackageSheetState extends ConsumerState<PackageSheet>
    with CatalogForm<PackageSheet> {
  late final package = widget.package;
  late String name = package?.name ?? '';
  late String console = package?.consoleType ?? '';
  late int minutes = package?.durationMinutes ?? 60;
  late int price = package?.price ?? 10000;
  late bool active = package?.isActive ?? true;

  /// Hanya boleh dimulai pada hari & jam tertentu.
  late bool limited = package?.hasWindow ?? false;

  /// Jam lama paketnya; null = belum pernah dibatasi.
  late final _old = (package?.hasWindow ?? false) ? package : null;
  late final Set<int> days = {
    ...?_old?.availableDays,
    if (_old == null) ...[1, 2, 3, 4, 5],
  };
  late int from = _old?.availableStart ?? 510;
  late int until = _old?.availableEnd ?? 690;

  /// Isi kombo: id produk → jumlah.
  late final combo = {
    for (final it in package?.items ?? const <PackageItem>[])
      it.productId: it.qty,
  };
  String? picked;

  @override
  void refreshData(ProviderContainer c) => c.invalidate(packagesProvider);

  Future<void> save() async {
    if (name.trim().isEmpty) return fail('Nama paket wajib diisi.');
    if (minutes < 1) return fail('Durasi minimal 1 menit.');
    if (limited && days.isEmpty) {
      return fail('Pilih minimal satu hari berlaku.');
    }
    if (limited && from == until && from != 0) {
      return fail('Jam mulai dan selesai paket tidak boleh sama.');
    }
    final body = {
      'name': name.trim(),
      'console_type': console,
      'duration_minutes': minutes,
      'price': price,
      'is_active': active,
      'items': [
        for (final e in combo.entries) {'product_id': e.key, 'qty': e.value},
      ],
      'available_days': limited ? ([...days]..sort()) : <int>[],
      'available_start': limited ? from : 0,
      'available_end': limited ? until : 0,
    };
    await submit(
      (api) => package == null
          ? api.post('/packages', body)
          : api.put('/packages/${package!.id}', body),
      done: 'Paket disimpan',
    );
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: package == null ? 'Paket baru' : 'Ubah paket',
    subtitle: 'Waktu main prabayar dengan harga tetap.',
    icon: Icons.inventory_2_outlined,
    closable: !saving,
    actions: formActions(
      editing: package != null,
      onSave: save,
      onRemove: () => remove(
        '/packages/${package!.id}',
        title: 'Hapus paket ${package!.name}?',
        message: 'Sesi yang sudah berjalan dengan paket ini tidak terpengaruh.',
        done: 'Paket dihapus',
      ),
    ),
    child: formBody([
      Field(
        label: 'Nama paket',
        child: AppInput(
          initial: name,
          autofocus: package == null,
          hint: '3 Jam Hemat',
          onChanged: (v) => name = v,
        ),
      ),
      Field(
        label: 'Berlaku untuk',
        child: ChoiceWrap(
          value: console,
          options: {
            '': 'Semua stasiun',
            for (final c in {
              ...consoleTypes,
              if (console.isNotEmpty) console,
            })
              c: c,
          },
          onChanged: (v) => setState(() => console = v),
        ),
      ),
      FieldRow(
        children: [
          Field(
            label: 'Durasi (menit)',
            hint: minutes > 0 ? Fmt.minutes(minutes) : null,
            child: AppInput(
              initial: '$minutes',
              digitsOnly: true,
              maxLength: 5,
              onChanged: (v) => setState(() => minutes = int.tryParse(v) ?? 0),
            ),
          ),
          Field(
            label: 'Harga',
            hint: minutes > 0 && price > 0
                ? '≈ ${Fmt.rupiah(hourlyPrice(price, minutes))}/jam'
                : null,
            child: MoneyInput(
              value: price,
              onChanged: (v) => setState(() => price = v),
            ),
          ),
        ],
      ),
      _combo(),
      ..._window(),
      SwitchRow(
        title: 'Aktif · tampil di TV dan dialog mulai sesi',
        value: active,
        onChanged: (v) => setState(() => active = v),
      ),
    ]),
  );

  List<Widget> _window() => [
    SwitchRow(
      title: 'Hanya pada hari & jam tertentu',
      subtitle:
          'Mis. paket pagi Senin–Jumat 08.30–11.30. Mati = berlaku kapan saja.',
      value: limited,
      onChanged: (v) => setState(() => limited = v),
    ),
    if (limited) ...[
      DayPicker(
        days,
        onToggle: (d) => setState(() => days.remove(d) ? null : days.add(d)),
      ),
      FieldRow(
        children: [
          Field(
            label: 'Mulai main dari jam',
            child: TimeButton(
              from,
              (v) => setState(() => from = v),
              label: 'Mulai main dari jam',
            ),
          ),
          Field(
            label: 'Sampai jam',
            hint: from == 0 && until == 0
                ? 'Sepanjang hari'
                : until < from
                ? 'Melewati tengah malam'
                : null,
            child: TimeButton(
              until,
              (v) => setState(() => until = v),
              label: 'Sampai jam',
            ),
          ),
        ],
      ),
      if (days.isNotEmpty)
        NoticeBox(
          '${windowLabel(days, from, until)}. Yang dibatasi jam mulai; waktu mainnya tetap penuh walau melewati jam ini.',
          tone: Tone.primary,
        ),
    ],
  ];

  Widget _combo() {
    final all = ref.watch(productsProvider).value ?? const <Product>[];
    final products = [
      for (final p in all)
        if (p.isActive) p,
    ];
    final names = {
      for (final it in package?.items ?? const <PackageItem>[])
        it.productId: it.productName,
      for (final p in all) p.id: p.name,
    };
    final pick = picked ?? products.firstOrNull?.id;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Item F&B Kombo (opsional)', style: AppText.bold),
              ),
              if (combo.isNotEmpty) const Pill('Kombo', tone: Tone.purple),
            ],
          ),
          const Text(
            'Otomatis masuk pesanan Rp0 & potong stok saat sesi paket dimulai.',
            style: AppText.caption,
          ),
          if (products.isEmpty)
            const Text(
              'Tambahkan produk aktif di menu Produk F&B terlebih dahulu untuk membuat Paket Kombo.',
              style: AppText.caption,
            )
          else
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppSelect(
                    value: pick,
                    options: {
                      for (final p in products)
                        p.id: '${p.name} · ${Fmt.rupiah(p.price)}',
                    },
                    onChanged: (v) => setState(() => picked = v),
                  ),
                ),
                AppButton(
                  'Tambah',
                  icon: Icons.add_rounded,
                  kind: ButtonKind.outline,
                  onPressed: pick == null
                      ? null
                      : () => setState(
                          () => combo.update(
                            pick,
                            (n) => n + 1,
                            ifAbsent: () => 1,
                          ),
                        ),
                ),
              ],
            ),
          for (final e in combo.entries)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      names[e.key] ?? 'Produk',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold.copyWith(fontSize: 13),
                    ),
                  ),
                  QtyStepper(
                    value: e.value,
                    onChanged: (v) => setState(
                      () => v == 0 ? combo.remove(e.key) : combo[e.key] = v,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => combo.remove(e.key)),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: AppColors.danger,
                    ),
                    tooltip: 'Hapus item',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
