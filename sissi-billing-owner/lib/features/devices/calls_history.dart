import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// 15 panggilan terakhir dari TV: panggil kasir, pesan makanan, tambah waktu.
class CallsHistory extends ConsumerStatefulWidget {
  const CallsHistory({super.key});

  @override
  ConsumerState<CallsHistory> createState() => _CallsHistoryState();
}

class _CallsHistoryState extends ConsumerState<CallsHistory> {
  String? busy;

  Future<void> act(DeviceCall c, {required bool approve}) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => busy = c.id);
    try {
      await container
          .read(apiProvider)
          .post('/calls/${c.id}/${approve ? 'approve' : 'done'}');
      container.read(realtimeProvider.notifier).removeCall(c.id);
      container.read(refreshSignal('calls').notifier).bump();
      Toast.success(
        approve
            ? 'Permintaan ${c.stationName} disetujui'
            : 'Panggilan ${c.stationName} selesai',
        'TV sudah diberi tahu.',
      );
    } on ApiException catch (e) {
      Toast.error(approve ? 'Gagal menyetujui' : 'Gagal', e.message);
    }
    if (mounted) setState(() => busy = null);
  }

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Riwayat panggilan TV',
    subtitle: 'Panggil kasir, pesan makanan, dan minta tambah waktu',
    icon: Icons.notifications_active_outlined,
    child: AsyncView(
      value: ref.watch(callHistoryProvider),
      onRetry: () => ref.invalidate(callHistoryProvider),
      builder: (calls) => calls.isEmpty
          ? const Text('Belum ada panggilan.', style: AppText.sub)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, c) in calls.take(15).indexed) ...[
                  if (i > 0) const Divider(height: 20),
                  _row(c),
                ],
              ],
            ),
    ),
  );

  Widget _row(DeviceCall c) {
    final open = c.status == 'open';
    final ago = Fmt.ago(c.createdAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            Pill(
              open ? 'Baru' : 'Selesai',
              tone: open ? Tone.primary : Tone.success,
              dot: open,
            ),
            Expanded(
              child: Text(
                c.stationName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bold,
              ),
            ),
            Expanded(
              child: Text(
                c.handledBy.isEmpty ? ago : '$ago · ${c.handledBy}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppText.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(callText(c), style: AppText.sub.copyWith(color: AppColors.ink)),
        if (open) ...[
          const SizedBox(height: 8),
          Row(
            spacing: 8,
            children: [
              if (c.actionable)
                AppButton(
                  'Setujui',
                  small: true,
                  loading: busy == c.id,
                  onPressed: () => act(c, approve: true),
                ),
              AppButton(
                c.actionable ? 'Tutup saja' : 'Selesai',
                small: true,
                kind: ButtonKind.soft,
                onPressed: busy == c.id ? null : () => act(c, approve: false),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
