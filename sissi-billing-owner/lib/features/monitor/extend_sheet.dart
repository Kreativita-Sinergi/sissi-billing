import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/monitor/checkout.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Tambah waktu sesi paket: menit cepat, paket, atau saldo waktu member.
class ExtendSheet extends ConsumerStatefulWidget {
  const ExtendSheet(this.stationId, {super.key});
  final String stationId;

  @override
  ConsumerState<ExtendSheet> createState() => _ExtendSheetState();
}

class _ExtendSheetState extends ConsumerState<ExtendSheet> {
  int _minutes = 30;
  String? _packageId;
  bool _fromMember = false;
  bool _loading = false;

  void _pick({int minutes = 0, String? packageId, bool member = false}) =>
      setState(() {
        _minutes = minutes;
        _packageId = packageId;
        _fromMember = member;
      });

  Future<void> _submit(Station s) async {
    setState(() => _loading = true);
    final ok = await ref
        .read(monitorActionsProvider.notifier)
        .extend(
          s,
          memberTime: _fromMember,
          packageId: _packageId,
          minutes: _minutes,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) Navigator.pop(context);
  }

  /// Sesi bayar di muka: tambah waktu langsung dibayar.
  Future<void> _payAndExtend(Station s, RentalPackage? pkg, int price) async {
    final ok = await showExtendPayment(
      context,
      ref,
      s,
      extra: (
        label: 'Tambah ${pkg?.name ?? Fmt.minutes(_minutes)}',
        amount: price,
        caption: pkg != null
            ? Fmt.minutes(pkg.durationMinutes)
            : '${Fmt.rupiah(s.session!.pricePerHour)}/jam',
      ),
      packageId: pkg?.id,
      minutes: pkg == null ? _minutes : null,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(
      realtimeProvider.select((r) => r.stations[widget.stationId]),
    );
    final session = s?.session;
    if (s == null || session == null) {
      return const AppSheet(
        title: 'Tambah waktu',
        child: EmptyState(title: 'Sesi sudah selesai'),
      );
    }
    final packages = packagesFor(
      ref.watch(packagesProvider).value ?? const [],
      s.consoleType,
      at: serverNow(),
    );
    final member = (ref.watch(membersProvider).value ?? const <Member>[])
        .where((m) => m.id == session.memberId)
        .firstOrNull;
    final balance = member?.timeMinutes ?? 0;
    final pkg = packages.where((p) => p.id == _packageId).firstOrNull;
    final add = _fromMember ? balance : pkg?.durationMinutes ?? _minutes;
    final price = pkg?.price ?? priceFor(_minutes, session.pricePerHour);
    final ended = session.status == 'ended';
    int remaining(DateTime? now) => ended ? 0 : session.liveRemaining(now) ?? 0;

    return AppSheet(
      title: 'Tambah waktu ${s.name}',
      subtitle: ended
          ? 'Waktu sudah habis. Tambah waktu untuk membuka layar TV lagi.'
          : 'Sisa ${Fmt.duration(remaining(null))}',
      icon: Icons.more_time_rounded,
      actions: [
        if (session.prepaid && !_fromMember && add > 0) ...[
          AppButton(
            'Tambah, bayar nanti',
            kind: ButtonKind.outline,
            loading: _loading,
            onPressed: () => _submit(s),
          ),
          AppButton(
            'Bayar & Tambah',
            icon: Icons.account_balance_wallet_outlined,
            onPressed: () => _payAndExtend(s, pkg, price),
          ),
        ] else
          AppButton(
            add == 0
                ? 'Pilih durasi'
                : _fromMember
                ? 'Tambah ${Fmt.minutes(add)} dari saldo member'
                : 'Tambah ${Fmt.minutes(add)} · ${Fmt.rupiah(price)}',
            loading: _loading,
            onPressed: add == 0 ? null : () => _submit(s),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (member != null && balance > 0)
            ChoiceCard(
              title: 'Saldo waktu ${member.name}',
              subtitle: 'Pakai semua sisa ${Fmt.minutes(balance)}',
              trailing: 'Rp0',
              selected: _fromMember,
              onTap: () => _pick(member: true),
            ),
          Field(
            label: 'Cepat',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [15, 30, 45, 60, 90, 120])
                  ChoiceTag(
                    '+${Fmt.minutes(m)} · ${Fmt.rupiahCompact(priceFor(m, session.pricePerHour))}',
                    selected: _minutes == m,
                    onTap: () => _pick(minutes: m),
                  ),
              ],
            ),
          ),
          if (packages.isNotEmpty)
            Field(
              label: 'Atau pakai paket',
              child: ResponsiveGrid(
                minWidth: 140,
                gap: 10,
                children: [
                  for (final p in packages)
                    ChoiceCard(
                      title: p.name,
                      subtitle: Fmt.minutes(p.durationMinutes),
                      trailing: Fmt.rupiah(p.price),
                      selected: _packageId == p.id,
                      onTap: () => _pick(packageId: p.id),
                    ),
                ],
              ),
            ),
          if (add > 0)
            Live(
              builder: (_, now) => NoticeBox(
                'Selesai baru sekitar jam ${Fmt.time(now.add(Duration(seconds: remaining(now) + add * 60)))}'
                ' · total paket ${Fmt.minutes(session.bookedMinutes + add)}',
                tone: Tone.primary,
                icon: Icons.schedule_rounded,
              ),
            )
          else
            const Text('Pilih durasi tambahan', style: AppText.sub),
        ],
      ),
    );
  }
}
