import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';

/// Makin kecil makin mendesak: waktu habis, sisa paket, argo, lalu kosong.
int stationUrgency(Station s, DateTime now) {
  final ss = s.session;
  if (ss == null) return 1 << 40;
  if (s.status == 'ended') return -1;
  return ss.liveRemaining(now) ?? 1 << 30;
}

/// Status stasiun langsung dari realtime, yang paling mendesak di atas.
class LiveStations extends ConsumerWidget {
  const LiveStations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rt = ref.watch(realtimeProvider);
    final settings = ref.watch(settingsProvider).value;
    final user = ref.watch(authProvider.select((s) => s.user));
    final warn = (settings?.warnBeforeMinutes ?? 5) * 60;
    final all = rt.sorted
        .where((s) => stationAllowed(s.kind, user, settings))
        .toList();
    return SectionCard(
      title: 'Stasiun sekarang',
      subtitle: 'Yang paling mendesak di atas',
      icon: Icons.tv_rounded,
      action: TextButton(
        onPressed: () => context.go('/monitor'),
        child: const Text('Semua'),
      ),
      child: all.isEmpty
          ? Text(
              rt.loaded ? 'Belum ada stasiun.' : 'Menyambung ke stasiun…',
              style: AppText.sub,
            )
          : Live(
              builder: (_, now) {
                final order = {
                  for (final (i, s) in all.indexed)
                    s.id: (stationUrgency(s, now), i),
                };
                final list = [...all]
                  ..sort((a, b) {
                    final (ua, ia) = order[a.id]!;
                    final (ub, ib) = order[b.id]!;
                    return ua != ub ? ua.compareTo(ub) : ia.compareTo(ib);
                  });
                return Column(
                  children: [
                    for (final s in list.take(7)) _Row(s, now, warn),
                  ],
                );
              },
            ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.s, this.now, this.warn);
  final Station s;
  final DateTime now;
  final int warn;

  @override
  Widget build(BuildContext context) {
    final ss = s.session;
    final left = ss?.liveRemaining(now);
    final urgent =
        ss != null && (s.status == 'ended' || (left != null && left <= warn));
    final text = ss == null
        ? statusLabel(s.status)
        : s.status == 'ended'
        ? 'Waktu habis · ${Fmt.rupiah(ss.liveTotal(now))}'
        : '${s.status == 'paused' ? 'Dijeda · ' : ''}'
              '${ss.isPackage ? 'Sisa ${Fmt.clock(left ?? 0)}' : 'Argo ${Fmt.clock(ss.livePlayed(now))}'}';
    return InkWell(
      onTap: () => context.go('/monitor?station=${s.id}'),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: switch (s.status) {
                  'running' => AppColors.success,
                  'paused' => AppColors.warning,
                  'ended' => AppColors.danger,
                  'idle' => AppColors.primary,
                  _ => AppColors.muted,
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(s.consoleType, style: AppText.caption),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: AppText.money.copyWith(
                fontSize: 13,
                color: ss == null
                    ? AppColors.muted
                    : urgent
                    ? AppColors.danger
                    : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
