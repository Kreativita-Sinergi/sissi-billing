import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

const _iotProviders = {
  'tasmota': 'Tasmota',
  'esphome': 'ESPHome',
  'webhook': 'Webhook',
  'tuya_bridge': 'Tuya Bridge',
  'hdmi_cec': 'Lewat TV / STB',
};

/// Data stasiun + kontrol daya IoT; [station] null = stasiun baru.
class StationSheet extends ConsumerStatefulWidget {
  const StationSheet({this.station, super.key});
  final Station? station;

  @override
  ConsumerState<StationSheet> createState() => _StationSheetState();
}

class _StationSheetState extends ConsumerState<StationSheet>
    with CatalogForm<StationSheet> {
  late final station = widget.station;
  late String code = station?.code ?? '';
  late String name = station?.name ?? '';
  late String note = station?.note ?? '';
  late String order =
      '${station?.sortOrder ?? ref.read(realtimeProvider).stations.length + 1}';
  late String kind = station?.kind ?? 'console';
  late final console = TextEditingController(
    text: station?.consoleType ?? 'PS4',
  );
  late String? plan = station?.ratePlanId;
  late bool active = station?.isActive ?? true;
  late bool iot = station?.iotEnabled ?? false;
  late String provider = (station?.iotProvider ?? '').isEmpty
      ? 'tasmota'
      : station!.iotProvider;
  late String endpoint = station?.iotEndpoint ?? '';
  late String deviceId = station?.iotDeviceId ?? '';
  String token = '';
  late bool autoOn = station?.iotAutoOn ?? true;
  late bool autoOff = station?.iotAutoOff ?? true;
  late String delay = '${station?.iotOffDelaySec ?? 15}';

  bool get viaTv => provider == 'hdmi_cec';
  bool get pc => kind == 'pc';

  /// Tarif yang cocok dengan konsolnya tampil duluan.
  List<RatePlan> get plans {
    final all = ref.read(ratePlansProvider).value ?? const <RatePlan>[];
    bool fits(RatePlan p) => p.consoleType == console.text;
    return [...all.where(fits), ...all.where((p) => !fits(p))];
  }

  String? get planId => (plan ?? '').isEmpty ? plans.firstOrNull?.id : plan;

  @override
  void dispose() {
    console.dispose();
    super.dispose();
  }

  @override
  void refreshData(ProviderContainer c) {
    c.invalidate(ratePlansProvider);
    unawaited(c.read(realtimeProvider.notifier).refresh());
  }

  void pickKind(String k) {
    // Server menolak ganti jenis selama perangkatnya masih terpasang.
    if (station?.device != null) {
      if (k == kind) return;
      return Toast.error(
        'Tidak bisa diganti',
        'Lepas dulu ${deviceNoun(kind)} yang terpasang di Perangkat.',
      );
    }
    setState(() {
      kind = k;
      console.text = stationClasses[k]!.first;
    });
  }

  Future<void> save() async {
    if (code.trim().isEmpty || name.trim().isEmpty) {
      return fail('Kode dan nama wajib diisi.');
    }
    if (planId == null) return fail('Buat tarif per jam terlebih dahulu.');
    if (iot && !viaTv && endpoint.trim().isEmpty) {
      return fail('URL endpoint IoT wajib diisi untuk provider ini.');
    }
    if (iot && provider == 'esphome' && deviceId.trim().isEmpty) {
      return fail('Device ID wajib diisi untuk ESPHome.');
    }
    final body = {
      'code': code.trim().toUpperCase(),
      'name': name.trim(),
      'kind': kind,
      'console_type': console.text,
      'rate_plan_id': planId,
      'sort_order': int.tryParse(order) ?? 0,
      'is_active': active,
      'note': note.trim(),
      'iot_enabled': iot,
      'iot_provider': iot ? provider : '',
      'iot_endpoint': iot && !viaTv ? endpoint.trim() : '',
      'iot_device_id': iot ? deviceId.trim() : '',
      if (token.trim().isNotEmpty) 'iot_token': token.trim(),
      'iot_auto_on': autoOn,
      'iot_auto_off': autoOff,
      'iot_off_delay_sec': (int.tryParse(delay) ?? 15).clamp(0, 600),
    };
    await submit(
      (api) => station == null
          ? api.post('/stations', body)
          : api.put('/stations/${station!.id}', body),
      done: station == null ? 'Stasiun ditambahkan' : 'Stasiun diperbarui',
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ratePlansProvider);
    final s = station;
    final busy = s?.session != null;
    final plans = this.plans;
    return AppSheet(
      title: s == null ? 'Stasiun baru' : 'Ubah ${s.name}',
      subtitle: s == null
          ? 'Satu stasiun = satu TV + konsol, atau satu PC warnet.'
          : '${s.code} · ${kindLabel[kind]} · ${s.consoleType}',
      icon: pc ? Icons.computer_rounded : Icons.tv_rounded,
      closable: !saving,
      actions: formActions(
        editing: s != null,
        onSave: save,
        removeLabel: busy ? 'Sedang dipakai' : 'Hapus',
        onRemove: busy
            ? null
            : () => remove(
                '/stations/${s!.id}',
                title: 'Hapus ${s.name}?',
                message:
                    'Riwayat transaksinya tetap tersimpan. ${deviceNoun(kind)} yang terpasang akan dilepas.',
                done: 'Stasiun dihapus',
              ),
      ),
      child: formBody([
        FieldRow(
          flex: const [2, 3],
          children: [
            Field(
              label: 'Kode',
              child: AppInput(
                initial: code,
                autofocus: s == null,
                hint: pc ? 'PC09' : 'TV09',
                maxLength: 12,
                capitalization: TextCapitalization.characters,
                onChanged: (v) => code = v,
              ),
            ),
            Field(
              label: 'Nama',
              child: AppInput(
                initial: name,
                hint: pc ? 'PC 09' : 'TV 09',
                capitalization: TextCapitalization.words,
                onChanged: (v) => name = v,
              ),
            ),
          ],
        ),
        Field(
          label: 'Jenis stasiun',
          child: ChoiceWrap(
            value: kind,
            options: const {
              'console': 'PlayStation / konsol',
              'pc': 'PC warnet',
            },
            onChanged: pickKind,
          ),
        ),
        Field(
          label: pc ? 'Kelas PC' : 'Jenis konsol',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              ChoiceWrap(
                value: console.text,
                options: {for (final c in stationClasses[kind]!) c: c},
                onChanged: (v) => setState(() => console.text = v),
              ),
              AppInput(
                controller: console,
                hint: 'atau ketik kelas sendiri',
                maxLength: 40,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        Field(
          label: 'Tarif per jam',
          hint: plans.isEmpty
              ? 'Belum ada tarif — tambahkan di tab Tarif per jam.'
              : null,
          child: AppSelect(
            value: planId,
            options: {
              for (final p in plans)
                p.id:
                    '${p.name} · ${Fmt.rupiah(p.pricePerHour)}/jam${p.consoleType == console.text ? '' : ' (${p.consoleType})'}${p.isActive ? '' : ' · nonaktif'}',
            },
            onChanged: (v) => setState(() => plan = v),
          ),
        ),
        FieldRow(
          flex: const [2, 5],
          children: [
            Field(
              label: 'Urutan',
              child: AppInput(
                initial: order,
                digitsOnly: true,
                maxLength: 5,
                onChanged: (v) => order = v,
              ),
            ),
            Field(
              label: 'Catatan',
              child: AppInput(
                initial: note,
                hint: 'mis. stik kiri agak drift',
                onChanged: (v) => note = v,
              ),
            ),
          ],
        ),
        SwitchRow(
          title: 'Aktif',
          subtitle:
              'Matikan saat stasiun sedang diperbaiki (status Perawatan).',
          value: active,
          onChanged: (v) => setState(() => active = v),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                SwitchRow(
                  title: 'Kontrol Daya / IoT (Smart Plug & TV)',
                  subtitle:
                      'Nyalakan dan matikan daya konsol/TV otomatis mengikuti sesi.',
                  value: iot,
                  onChanged: (v) => setState(() => iot = v),
                ),
                if (iot) ..._iotFields(),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  List<Widget> _iotFields() {
    final saved = station?.iotTokenSet ?? false;
    return [
      Field(
        label: 'Provider IoT',
        child: ChoiceWrap(
          value: provider,
          options: _iotProviders,
          onChanged: (v) => setState(() => provider = v),
        ),
      ),
      if (viaTv)
        const NoticeBox(
          'Memakai perintah Nyalakan / Matikan TV di Perangkat → Input & kontrol TV (alat IR, HTTP, atau HDMI-CEC). Atur dan coba dulu di sana.',
        )
      else ...[
        Field(
          label: 'URL Endpoint Smart Plug / Bridge',
          hint: 'Gunakan http:// atau https://',
          child: AppInput(
            initial: endpoint,
            hint: 'http://192.168.1.50',
            keyboard: TextInputType.url,
            onChanged: (v) => endpoint = v,
          ),
        ),
        Field(
          label: provider == 'esphome'
              ? 'Device ID (wajib)'
              : 'Device ID (opsional)',
          child: AppInput(
            initial: deviceId,
            hint: 'relay_tv01',
            onChanged: (v) => deviceId = v,
          ),
        ),
        Field(
          label: 'Token / user:pass',
          hint: saved ? 'Tersimpan · kosongkan bila tidak diubah' : 'Opsional',
          child: AppInput(
            obscure: true,
            hint: saved ? '••••••••' : 'Bearer / user:pass',
            onChanged: (v) => token = v,
          ),
        ),
      ],
      SwitchRow(
        title: 'Auto nyala',
        subtitle: 'Saat sesi dimulai',
        value: autoOn,
        onChanged: (v) => setState(() => autoOn = v),
      ),
      SwitchRow(
        title: 'Auto mati',
        subtitle: 'Saat sesi selesai',
        value: autoOff,
        onChanged: (v) => setState(() => autoOff = v),
      ),
      if (autoOff)
        Field(
          label: 'Jeda matikan otomatis (detik)',
          hint: 'Dibatalkan otomatis bila sesi baru dimulai sebelum jeda habis',
          child: AppInput(
            initial: delay,
            hint: '15',
            digitsOnly: true,
            maxLength: 3,
            onChanged: (v) => delay = v,
          ),
        ),
    ];
  }
}
