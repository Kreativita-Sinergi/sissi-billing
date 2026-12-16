import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Tarif per jam; [plan] null = tarif baru.
class RatePlanSheet extends ConsumerStatefulWidget {
  const RatePlanSheet({this.plan, super.key});
  final RatePlan? plan;

  @override
  ConsumerState<RatePlanSheet> createState() => _RatePlanSheetState();
}

class _RatePlanSheetState extends ConsumerState<RatePlanSheet>
    with CatalogForm<RatePlanSheet> {
  late final plan = widget.plan;
  late String name = plan?.name ?? '';
  late String console = plan?.consoleType ?? 'PS4';
  late int price = plan?.pricePerHour ?? 8000;
  late int minMinutes = plan?.minMinutes ?? 30;
  late int rounding = plan?.roundingMinutes ?? 5;
  late bool active = plan?.isActive ?? true;

  @override
  void refreshData(ProviderContainer c) {
    c.invalidate(ratePlansProvider);
    // Harga per jam di monitor ikut berubah.
    unawaited(c.read(realtimeProvider.notifier).refresh());
  }

  Future<void> save() async {
    if (name.trim().isEmpty) return fail('Nama tarif wajib diisi.');
    final body = {
      'name': name.trim(),
      'console_type': console,
      'price_per_hour': price,
      'min_minutes': minMinutes,
      'rounding_minutes': rounding.clamp(1, 60),
      'is_active': active,
    };
    await submit(
      (api) => plan == null
          ? api.post('/rate-plans', body)
          : api.put('/rate-plans/${plan!.id}', body),
      done: 'Tarif disimpan',
    );
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: plan == null ? 'Tarif baru' : 'Ubah tarif',
    subtitle: plan == null
        ? 'Harga argo per jam untuk satu jenis konsol.'
        : '${plan!.name} · dipakai ${plan!.stationCount} stasiun',
    icon: Icons.account_balance_wallet_outlined,
    closable: !saving,
    actions: formActions(
      editing: plan != null,
      onSave: save,
      onRemove: () => remove(
        '/rate-plans/${plan!.id}',
        title: 'Hapus tarif ${plan!.name}?',
        message: plan!.stationCount > 0
            ? 'Tarif ini masih dipakai ${plan!.stationCount} stasiun. Pindahkan stasiunnya ke tarif lain dulu.'
            : 'Tarif khusus di dalamnya ikut terhapus.',
        done: 'Tarif dihapus',
      ),
    ),
    child: formBody([
      Field(
        label: 'Nama tarif',
        child: AppInput(
          initial: name,
          autofocus: plan == null,
          hint: 'Reguler PS4',
          onChanged: (v) => name = v,
        ),
      ),
      Field(
        label: 'Konsol',
        child: ChoiceWrap(
          value: console,
          options: {
            for (final c in {...consoleTypes, console}) c: c,
          },
          onChanged: (v) => setState(() => console = v),
        ),
      ),
      Field(
        label: 'Harga per jam',
        child: MoneyInput(
          value: price,
          onChanged: (v) => setState(() => price = v),
        ),
      ),
      FieldRow(
        children: [
          Field(
            label: 'Minimal (menit)',
            child: AppInput(
              initial: '$minMinutes',
              digitsOnly: true,
              maxLength: 4,
              onChanged: (v) =>
                  setState(() => minMinutes = int.tryParse(v) ?? 0),
            ),
          ),
          Field(
            label: 'Bulatkan per (mnt)',
            child: AppInput(
              initial: '$rounding',
              digitsOnly: true,
              maxLength: 2,
              onChanged: (v) => setState(() => rounding = int.tryParse(v) ?? 1),
            ),
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.peach,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            const Row(
              children: [
                Icon(
                  Icons.calculate_outlined,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
                SizedBox(width: 8),
                Text(
                  'Simulasi tagihan argo',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final m in const [10, 47, 60, 95])
              InfoRow(
                'Main $m menit',
                Fmt.rupiah(simulateBill(price, minMinutes, rounding, m)),
              ),
          ],
        ),
      ),
      SwitchRow(
        title: 'Aktif',
        value: active,
        onChanged: (v) => setState(() => active = v),
      ),
    ]),
  );
}
