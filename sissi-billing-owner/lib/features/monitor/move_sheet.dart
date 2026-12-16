import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Pindah stasiun; ditutup dengan stasiun tujuan bila berhasil.
class MoveSheet extends ConsumerStatefulWidget {
  const MoveSheet(this.station, {super.key});
  final Station station;

  @override
  ConsumerState<MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends ConsumerState<MoveSheet> {
  String? _moving;

  Future<void> _move(Station t) async {
    setState(() => _moving = t.id);
    final ok = await ref
        .read(monitorActionsProvider.notifier)
        .move(widget.station, t);
    if (!mounted) return;
    setState(() => _moving = null);
    if (ok) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.station;
    // Hanya ke stasiun sejenis (PlayStation ↔ PlayStation, PC ↔ PC).
    final targets = ref
        .watch(realtimeProvider)
        .sorted
        .where((t) => t.id != s.id && t.status == 'idle' && t.kind == s.kind)
        .toList();
    return AppSheet(
      title: 'Pindahkan ${s.name}',
      subtitle:
          'Timer, paket, dan pesanan ikut pindah. Tarif tetap tarif awal.',
      icon: Icons.swap_horiz_rounded,
      child: targets.isEmpty
          ? const EmptyState(
              title: 'Tidak ada stasiun kosong',
              icon: Icons.swap_horiz_rounded,
            )
          : ResponsiveGrid(
              minWidth: 140,
              gap: 10,
              children: [
                for (final t in targets)
                  ChoiceCard(
                    title: t.name,
                    subtitle:
                        '${t.consoleType} · ${Fmt.rupiah(t.pricePerHour)}/jam',
                    selected: _moving == t.id,
                    onTap: _moving != null ? null : () => _move(t),
                  ),
              ],
            ),
    );
  }
}
