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
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Lonceng panggilan dari TV.
class CallsBell extends ConsumerWidget {
  const CallsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(realtimeProvider.select((s) => s.openCalls.length));
    return IconButton(
      onPressed: () => showSheet<void>(context, (_) => const _CallsSheet()),
      tooltip: 'Panggilan dari TV',
      style: IconButton.styleFrom(
        backgroundColor: n > 0 ? AppColors.primaryLight : AppColors.surfaceAlt,
        foregroundColor: n > 0 ? AppColors.primaryDark : AppColors.sub,
      ),
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text('$n'),
        backgroundColor: AppColors.danger,
        child: const Icon(Icons.notifications_outlined, size: 22),
      ),
    );
  }
}

class _CallsSheet extends ConsumerStatefulWidget {
  const _CallsSheet();

  @override
  ConsumerState<_CallsSheet> createState() => _CallsSheetState();
}

class _CallsSheetState extends ConsumerState<_CallsSheet> {
  String? _busy;

  /// Setujui pesanan/tambah waktu, atau tandai selesai.
  Future<void> _act(DeviceCall c, {required bool approve}) async {
    setState(() => _busy = c.id);
    try {
      await ref
          .read(apiProvider)
          .post('/calls/${c.id}/${approve ? 'approve' : 'done'}');
      if (!approve) {
        Toast.success(
          'Panggilan ${c.stationName} selesai',
          'TV sudah diberi tahu kasir sedang menuju.',
        );
      } else {
        Toast.success(
          c.kind == 'extend'
              ? 'Waktu ${c.stationName} ditambah'
              : 'Pesanan ${c.stationName} masuk tagihan',
          'TV sudah diberi tahu.',
        );
      }
      if (!mounted) return;
      ref.read(realtimeProvider.notifier).removeCall(c.id);
      ref.read(refreshSignal('calls').notifier).bump();
    } on ApiException catch (e) {
      Toast.error(approve ? 'Gagal menyetujui' : 'Gagal', e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calls = ref.watch(realtimeProvider.select((s) => s.openCalls));
    return AppSheet(
      title: 'Panggilan dari TV',
      icon: Icons.notifications_active_outlined,
      child: calls.isEmpty
          ? const EmptyState(
              title: 'Tidak ada panggilan.',
              icon: Icons.notifications_off_outlined,
            )
          : Column(
              spacing: 10,
              children: [
                for (final c in calls)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.peach,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.stationName} · ${callKindLabel(c.kind)}',
                                style: AppText.title.copyWith(fontSize: 14),
                              ),
                              Text(
                                c.message.isEmpty
                                    ? callKindLabel(c.kind)
                                    : c.message,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.sub,
                              ),
                              Text(
                                Fmt.ago(c.createdAt),
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (c.actionable)
                              AppButton(
                                'Setujui',
                                small: true,
                                loading: _busy == c.id,
                                onPressed: () => _act(c, approve: true),
                              ),
                            AppButton(
                              c.actionable ? 'Tutup saja' : 'Selesai',
                              small: true,
                              kind: ButtonKind.ghost,
                              onPressed: _busy == c.id
                                  ? null
                                  : () => _act(c, approve: false),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
