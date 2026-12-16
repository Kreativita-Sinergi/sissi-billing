import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Pasangkan TV / PC baru dengan kode 6 digit, atau ganti nama / stasiun
/// [device] yang sudah terpasang.
class PairSheet extends ConsumerStatefulWidget {
  const PairSheet({this.code, this.device, super.key});

  /// Kode dari kartu "Menunggu dipasangkan".
  final String? code;
  final Device? device;

  @override
  ConsumerState<PairSheet> createState() => _PairSheetState();
}

class _PairSheetState extends ConsumerState<PairSheet> {
  late final device = widget.device;
  late String code = widget.code ?? '';
  late final name = TextEditingController(text: device?.name);
  late String? station = device?.stationId;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => loading = true);
    final n = name.text.trim();
    final ok = await runDevice(
      context,
      (api) => device == null
          ? api.post('/devices/pair', {
              'pair_code': code,
              'station_id': station,
              'name': n,
            })
          : api.put('/devices/${device!.id}', {
              'name': n,
              'station_id': station,
            }),
      device == null
          ? 'Perangkat berhasil dipasangkan 🎉'
          : 'Perangkat diperbarui',
    );
    if (!mounted) return;
    setState(() => loading = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = device;
    final pc = d?.kind == 'pc';
    // Perangkat terpasang hanya bisa pindah ke stasiun sejenis; untuk kode
    // baru, server yang menolak bila jenisnya tidak cocok.
    final stations = [
      for (final s in ref.watch(realtimeProvider).sorted)
        if (d == null || s.isPc == pc) s,
    ];
    final noun = d == null ? 'perangkat' : (pc ? 'PC' : 'TV');
    final ready = station != null && (d != null || code.length == 6);
    return AppSheet(
      title: d == null ? 'Pasangkan TV / PC' : 'Ubah ${d.name}',
      subtitle: d == null
          ? 'Kode 6 digit tampil di layar TV atau layar kunci PC yang belum dipasangkan'
          : null,
      icon: Icons.link_rounded,
      actions: [
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          d == null ? 'Pasangkan' : 'Simpan',
          loading: loading,
          onPressed: ready ? submit : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (d == null)
            Field(
              label: 'Kode pairing',
              child: _CodeInput(
                initial: code,
                onChanged: (v) => setState(() => code = v),
              ),
            ),
          Field(
            label: 'Untuk stasiun',
            child: stations.isEmpty
                ? const Text(
                    'Belum ada stasiun. Tambahkan dulu di Stasiun & Tarif.',
                    style: AppText.sub,
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in stations)
                        ChoiceTag(
                          s.device == null || s.device!.id == d?.id
                              ? s.name
                              : '${s.name} · ganti ${deviceNoun(s.kind)}',
                          selected: s.id == station,
                          onTap: () => setState(() {
                            station = s.id;
                            // Nama ikut stasiun selama belum diketik sendiri.
                            if (name.text.isEmpty ||
                                stations.any((x) => x.name == name.text)) {
                              name.text = s.name;
                            }
                          }),
                        ),
                    ],
                  ),
          ),
          Field(
            label: 'Nama $noun',
            hint: 'Tampil di monitor dan di layar $noun',
            child: AppInput(controller: name),
          ),
        ],
      ),
    );
  }
}

class _CodeInput extends StatelessWidget {
  const _CodeInput({required this.initial, required this.onChanged});
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    TextStyle style(Color color) => AppText.moneyBig.copyWith(
      fontSize: 30,
      letterSpacing: 10,
      color: color,
    );
    return TextFormField(
      initialValue: initial,
      autofocus: initial.isEmpty,
      onChanged: onChanged,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: 6,
      textAlign: TextAlign.center,
      style: style(AppColors.ink),
      decoration: InputDecoration(
        counterText: '',
        hintText: '000000',
        hintStyle: style(AppColors.lineStrong),
      ),
    );
  }
}
