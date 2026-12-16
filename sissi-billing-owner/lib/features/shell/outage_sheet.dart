import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Server sempat mati: pilih apakah waktu selama mati diganti atau tetap
/// dihitung.
class OutageSheet extends ConsumerStatefulWidget {
  const OutageSheet(this.outage, {super.key});
  final Outage outage;

  @override
  ConsumerState<OutageSheet> createState() => _OutageSheetState();
}

class _OutageSheetState extends ConsumerState<OutageSheet> {
  bool? _busy;

  Future<void> _resolve({required bool compensate}) async {
    setState(() => _busy = compensate);
    try {
      await ref.read(apiProvider).post('/outages/${widget.outage.id}/resolve', {
        'compensate': compensate,
      });
      Toast.success(
        compensate ? 'Waktu diganti' : 'Waktu tetap dihitung',
        compensate
            ? 'Sesi dilanjutkan tanpa memotong waktu pemain.'
            : 'Sesi dilanjutkan seperti tidak pernah dijeda.',
      );
      if (!mounted) return;
      ref.invalidate(outagesProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.outage;
    return AppSheet(
      title: 'Server sempat mati',
      subtitle:
          '${Fmt.time(o.startedAt)}–${Fmt.time(o.endedAt)} · ${Fmt.minutes(o.minutes)}. Sesi di bawah dijeda otomatis sejak server mati.',
      icon: Icons.bolt_rounded,
      tone: Tone.danger,
      actions: [
        AppButton(
          'Tetap dihitung',
          kind: ButtonKind.outline,
          loading: _busy == false,
          onPressed: _busy != null ? null : () => _resolve(compensate: false),
        ),
        AppButton(
          'Ganti waktu',
          loading: _busy ?? false,
          onPressed: _busy != null ? null : () => _resolve(compensate: true),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                for (final s in o.sessions.where((s) => s.held))
                  InfoRow(
                    s.customerName.isEmpty
                        ? s.stationName
                        : '${s.stationName} · ${s.customerName}',
                    s.billingMode == 'package' ? 'Paket' : 'Argo',
                  ),
              ],
            ),
          ),
          const Text.rich(
            TextSpan(
              text: 'Ganti waktu',
              style: TextStyle(fontWeight: FontWeight.w800),
              children: [
                TextSpan(
                  text:
                      ' (disarankan saat mati lampu): waktu sejak server mati tidak dihitung. Sisa paket utuh, argo tidak bertambah.',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            style: AppText.sub,
          ),
          const Text.rich(
            TextSpan(
              text: 'Tetap dihitung',
              style: TextStyle(fontWeight: FontWeight.w800),
              children: [
                TextSpan(
                  text:
                      ': pilih bila pemain tetap bisa main selama server mati. Paket yang jatahnya habis langsung berakhir.',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            style: AppText.sub,
          ),
          const Text(
            'Sesi juga bisa dilanjutkan satu per satu dari monitor (dihitung sebagai diganti).',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
