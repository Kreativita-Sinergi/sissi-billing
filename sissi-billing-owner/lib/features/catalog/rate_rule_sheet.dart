import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

const _presets = [
  (
    label: 'Happy hour siang (Sen–Jum 10–15)',
    icon: Icons.light_mode_outlined,
    name: 'Happy Hour',
    days: {1, 2, 3, 4, 5},
    start: 600,
    end: 900,
    factor: .7,
  ),
  (
    label: 'Tarif malam (22–02)',
    icon: Icons.dark_mode_outlined,
    name: 'Tarif Malam',
    days: {1, 2, 3, 4, 5, 6, 7},
    start: 1320,
    end: 120,
    factor: 1.25,
  ),
  (
    label: 'Akhir pekan',
    icon: Icons.calendar_month_outlined,
    name: 'Akhir Pekan',
    days: {6, 7},
    start: 600,
    end: 1439,
    factor: 1.15,
  ),
];

/// Aturan tarif per jam: happy hour siang, tarif malam, promo akhir pekan.
class RateRuleSheet extends ConsumerStatefulWidget {
  const RateRuleSheet({required this.plan, this.rule, super.key});
  final RatePlan plan;
  final RateRule? rule;

  @override
  ConsumerState<RateRuleSheet> createState() => _RateRuleSheetState();
}

class _RateRuleSheetState extends ConsumerState<RateRuleSheet>
    with CatalogForm<RateRuleSheet> {
  late final plan = widget.plan;
  late final rule = widget.rule;
  late final base = plan.pricePerHour;
  late final name = TextEditingController(text: rule?.name ?? 'Happy Hour');
  late int price = rule?.pricePerHour ?? round500(base * .7);
  late Set<int> days = {...?rule?.days, if (rule == null) ..._presets[0].days};
  late int start = rule?.startMinute ?? 600;
  late int end = rule?.endMinute ?? 900;
  late bool active = rule?.isActive ?? true;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  void refreshData(ProviderContainer c) {
    c.invalidate(ratePlansProvider);
    unawaited(c.read(realtimeProvider.notifier).refresh());
  }

  Future<void> save() async {
    if (days.isEmpty) return Toast.error('Pilih hari', 'Minimal satu hari.');
    final n = name.text.trim();
    if (n.isEmpty) {
      return Toast.error('Nama wajib diisi', 'Nama tampil di monitor & TV.');
    }
    final body = {
      'name': n,
      'days': days.toList()..sort(),
      'start_minute': start,
      'end_minute': end,
      'price_per_hour': price,
      'is_active': active,
    };
    await submit(
      (api) => rule == null
          ? api.post('/rate-plans/${plan.id}/rules', body)
          : api.put('/rate-rules/${rule!.id}', body),
      done: 'Aturan "$n" disimpan',
      detail: 'Harga di monitor & TV langsung menyesuaikan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final diff = base == 0 ? 0 : ((price - base) * 100 / base).round();
    return AppSheet(
      title: rule == null ? 'Tarif khusus baru' : 'Ubah ${rule!.name}',
      subtitle: '${plan.name} · harga normal ${Fmt.rupiah(base)}/jam',
      icon: Icons.percent_rounded,
      tone: Tone.purple,
      closable: !saving,
      actions: formActions(
        editing: rule != null,
        onSave: save,
        onRemove: () => remove(
          '/rate-rules/${rule!.id}',
          title: 'Hapus ${rule!.name}?',
          message: '${plan.name} kembali ke harga normal pada jam tersebut.',
          done: 'Aturan dihapus',
        ),
      ),
      child: formBody([
        if (rule == null)
          Field(
            label: 'Cepat',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in _presets)
                  ChoiceTag(
                    p.label,
                    icon: p.icon,
                    selected: false,
                    onTap: () => setState(() {
                      name.text = p.name;
                      days = {...p.days};
                      start = p.start;
                      end = p.end;
                      price = round500(base * p.factor);
                    }),
                  ),
              ],
            ),
          ),
        Field(
          label: 'Nama (tampil di monitor & TV)',
          child: AppInput(controller: name),
        ),
        Field(
          label: 'Hari',
          child: DayPicker(
            days,
            tone: Tone.purple,
            onToggle: (d) =>
                setState(() => days.remove(d) ? null : days.add(d)),
          ),
        ),
        FieldRow(
          children: [
            Field(
              label: 'Mulai',
              child: TimeButton(
                start,
                (v) => setState(() => start = v),
                label: 'Mulai',
              ),
            ),
            Field(
              label: 'Sampai',
              hint: end <= start ? 'Melewati tengah malam' : null,
              child: TimeButton(
                end,
                (v) => setState(() => end = v),
                label: 'Sampai',
              ),
            ),
          ],
        ),
        Field(
          label: 'Harga per jam',
          child: MoneyInput(
            value: price,
            onChanged: (v) => setState(() => price = v),
          ),
        ),
        NoticeBox(
          diff == 0
              ? 'Sama dengan harga normal.'
              : '${diff < 0 ? 'Lebih murah ${-diff}%' : 'Lebih mahal $diff%'} dari harga normal. Argo ditagih per menit sesuai jam main; sesi yang melewati jam ini otomatis kembali ke harga normal.',
          tone: Tone.purple,
        ),
        SwitchRow(
          title: 'Aktif',
          value: active,
          onChanged: (v) => setState(() => active = v),
        ),
      ]),
    );
  }
}
