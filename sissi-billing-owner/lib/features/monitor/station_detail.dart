import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/monitor/checkout.dart';
import 'package:sissi_billing_owner/features/monitor/extend_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/message_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/features/monitor/move_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/order_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/start_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/station_card.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Buka panel detail stasiun (juga dipakai dari Beranda).
Future<void> showStationDetail(BuildContext context, String stationId) =>
    showSheet<void>(context, (_) => StationDetailSheet(stationId));

class StationDetailSheet extends ConsumerStatefulWidget {
  const StationDetailSheet(this.stationId, {super.key});
  final String stationId;

  @override
  ConsumerState<StationDetailSheet> createState() => _StationDetailSheetState();
}

class _StationDetailSheetState extends ConsumerState<StationDetailSheet> {
  /// Berganti saat sesinya dipindah ke stasiun lain.
  late String _id = widget.stationId;

  Future<void> _move(Station s) async {
    final t = await showSheet<Station>(context, (_) => MoveSheet(s));
    if (t != null && mounted) setState(() => _id = t.id);
  }

  Future<void> _checkout(Station s) async {
    final paid = await showCheckout(context, ref, s);
    if (paid && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(realtimeProvider.select((r) => r.stations[_id]));
    if (s == null) {
      return const AppSheet(
        title: 'Stasiun',
        child: EmptyState(title: 'Stasiun tidak ditemukan'),
      );
    }
    final d = s.device;
    final session = s.session;
    return AppSheet(
      title: s.name,
      subtitle: '${s.consoleType} · ${s.ratePlanName}',
      icon: s.isPc ? Icons.computer_rounded : Icons.sports_esports_outlined,
      tone: statusTone(s.status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusPill(s.status),
              if (d == null)
                Pill(
                  'Belum ada ${deviceNoun(s.kind)}',
                  icon: Icons.link_off_rounded,
                )
              else
                Pill(
                  '${d.name} ${d.online ? 'online' : 'offline'}',
                  tone: d.online ? Tone.success : Tone.danger,
                  icon: s.isPc ? Icons.computer_rounded : Icons.tv_rounded,
                ),
            ],
          ),
          if (session == null)
            _Idle(s)
          else
            _Session(
              s,
              session,
              onMove: () => _move(s),
              onCheckout: () => _checkout(s),
            ),
          if (s.iotEnabled)
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: PowerRow(s),
            ),
          if (d != null) _DeviceActions(s, d),
        ],
      ),
    );
  }
}

class _DeviceActions extends ConsumerWidget {
  const _DeviceActions(this.s, this.d);
  final Station s;
  final DeviceBrief d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.read(monitorActionsProvider.notifier);
    final noun = deviceNoun(s.kind);
    Widget btn(
      String label,
      IconData icon,
      VoidCallback onPressed, {
      ButtonKind kind = ButtonKind.outline,
    }) => AppButton(
      label,
      small: true,
      icon: icon,
      kind: kind,
      onPressed: d.online ? onPressed : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(d.online ? noun : '$noun (offline)', style: AppText.title),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            btn(
              'Kirim pesan',
              Icons.chat_outlined,
              () => showSheet<void>(
                context,
                (_) => MessageSheet(title: s.name, device: d),
              ),
            ),
            btn(
              'Kenali (kedipkan layar)',
              Icons.visibility_outlined,
              () => a.identify(d.id),
            ),
            if (s.isPc) ...[
              btn(
                'Kunci layar',
                Icons.lock_outline_rounded,
                () => a.pcCommand(context, d, 'lock'),
              ),
              btn(
                'Restart PC',
                Icons.restart_alt_rounded,
                () => a.pcCommand(context, d, 'restart'),
              ),
              btn(
                'Matikan PC',
                Icons.power_settings_new_rounded,
                () => a.pcCommand(context, d, 'shutdown'),
                kind: ButtonKind.dangerSoft,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Idle extends ConsumerWidget {
  const _Idle(this.s);
  final Station s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = packagesFor(
      ref.watch(packagesProvider).value ?? const [],
      s.consoleType,
    );
    final maintenance = s.status == 'maintenance';
    final next = s.nextBooking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [AppColors.primaryDark, AppColors.primaryDeep],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                maintenance
                    ? 'Sedang perawatan'
                    : s.isPc
                    ? 'Siap dipakai'
                    : 'Siap dimainkan',
                style: AppText.h2.copyWith(color: Colors.white),
              ),
              Text(
                '${s.ratePlanName} · ${Fmt.rupiah(s.pricePerHour)}/jam',
                style: AppText.body.copyWith(color: Colors.white),
              ),
              if (s.hasSpecialRate)
                Text(
                  '${s.activeRateName} · normal ${Fmt.rupiah(s.basePricePerHour)}/jam',
                  style: AppText.sub.copyWith(color: Colors.white),
                ),
            ],
          ),
        ),
        AppButton(
          'Mulai Sesi',
          expand: true,
          icon: Icons.play_arrow_rounded,
          onPressed: maintenance
              ? null
              : () => showSheet<void>(context, (_) => StartSheet(s)),
        ),
        if (next != null)
          NoticeBox(
            'Booking berikutnya ${Fmt.time(next.startAt)}–${Fmt.time(next.endAt)} · ${next.customerName}',
            icon: Icons.calendar_month_outlined,
          ),
        const Text('Paket tersedia', style: AppText.title),
        if (packages.isEmpty)
          Text(
            'Belum ada paket untuk ${s.isPc ? 'kelas PC' : 'konsol'} ini.',
            style: AppText.sub,
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                for (final p in packages) ...[
                  InfoRow(
                    '${p.name} · ${Fmt.minutes(p.durationMinutes)}',
                    Fmt.rupiah(p.price),
                    color: AppColors.primaryDark,
                  ),
                  if (p.hasWindow)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        p.window,
                        style: AppText.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.info,
                        ),
                      ),
                    ),
                  if (p.items.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Kombo: ${comboText(p)}',
                        style: AppText.caption,
                      ),
                    ),
                ],
              ],
            ),
          ),
        if (s.note.isNotEmpty) Text('Catatan: ${s.note}', style: AppText.sub),
      ],
    );
  }
}

class _Session extends ConsumerWidget {
  const _Session(
    this.s,
    this.session, {
    required this.onMove,
    required this.onCheckout,
  });
  final Station s;
  final PlaySession session;
  final VoidCallback onMove;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      monitorActionsProvider.select((b) => b.contains(s.id)),
    );
    final a = ref.read(monitorActionsProvider.notifier);
    final detail = ref.watch(sessionDetailProvider(session.id));
    final ended = session.status == 'ended';
    Widget btn(
      String label,
      IconData icon,
      VoidCallback onPressed, [
      ButtonKind kind = ButtonKind.outline,
    ]) => AppButton(
      label,
      icon: icon,
      kind: kind,
      small: true,
      expand: true,
      onPressed: busy ? null : onPressed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        _TimerHero(session),
        // Bayar di muka yang lunas & masih main: tidak ada yang perlu dibayar.
        if (ended || !session.prepaid || (session.amountDue ?? 0) > 0)
          AppButton(
            ended
                ? 'Bayar ${Fmt.rupiah(session.liveDue())}'
                : session.prepaid
                ? 'Bayar kekurangan ${Fmt.rupiah(session.amountDue ?? 0)}'
                : 'Stop & bayar',
            expand: true,
            icon: Icons.account_balance_wallet_outlined,
            onPressed: busy ? null : onCheckout,
          ),
        ResponsiveGrid(
          minWidth: 120,
          maxColumns: 3,
          gap: 8,
          children: [
            if (session.isPackage)
              btn(
                'Tambah waktu',
                Icons.more_time_rounded,
                () => showSheet<void>(context, (_) => ExtendSheet(s.id)),
              ),
            if (session.status == 'running')
              btn('Jeda', Icons.pause_rounded, () => a.pause(s)),
            if (session.status == 'paused')
              btn(
                'Lanjut',
                Icons.play_arrow_rounded,
                () => a.resume(s),
                ButtonKind.success,
              ),
            btn(
              'Pesan F&B',
              Icons.local_cafe_outlined,
              () => showSheet<void>(context, (_) => OrderSheet(s)),
            ),
            btn('Pindah', Icons.swap_horiz_rounded, onMove),
            if (!ended)
              btn(
                'Stop',
                Icons.stop_rounded,
                () => a.stop(context, s),
                ButtonKind.dangerSoft,
              ),
            btn(
              'Batalkan',
              Icons.delete_outline_rounded,
              () => a.cancel(context, s),
              ButtonKind.dangerSoft,
            ),
          ],
        ),
        _Info(session),
        Row(
          children: [
            const Expanded(child: Text('Pesanan F&B', style: AppText.title)),
            Text(Fmt.rupiah(session.fnbAmount), style: AppText.money),
          ],
        ),
        if (session.orders.isEmpty)
          const Text('Belum ada pesanan.', style: AppText.sub)
        else
          AppCard(
            padding: const EdgeInsets.only(left: 14),
            child: Column(
              children: [
                for (final (i, o) in session.orders.indexed) ...[
                  if (i > 0) const Divider(),
                  Row(
                    spacing: 8,
                    children: [
                      Text(
                        '${o.qty}×',
                        style: AppText.money.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Expanded(
                        child: Text(o.productName, style: AppText.bold),
                      ),
                      Text(
                        o.isCombo ? 'Termasuk' : Fmt.rupiah(o.subtotal),
                        style: AppText.money,
                      ),
                      if (o.paid)
                        const Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: Pill('Lunas', tone: Tone.success),
                        )
                      else
                        IconButton(
                          onPressed: () => a.removeOrder(session, o),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                          tooltip: 'Hapus pesanan ${o.productName}',
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        const Text('Linimasa', style: AppText.title),
        AsyncView(
          value: detail,
          onRetry: () => ref.invalidate(sessionDetailProvider(session.id)),
          builder: (d) => _Timeline(d.events.reversed.toList()),
        ),
      ],
    );
  }
}

class _TimerHero extends StatelessWidget {
  const _TimerHero(this.session);
  final PlaySession session;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        colors: [AppColors.charcoal, AppColors.charcoalDeep],
      ),
    ),
    child: Live(
      builder: (_, now) {
        final v = LiveView(session, now, 0);
        return Row(
          children: [
            ProgressRing(
              value: v.ring,
              size: 76,
              color: v.paused
                  ? AppColors.warning
                  : v.ended
                  ? AppColors.danger
                  : AppColors.primary,
              track: Colors.white12,
              child: Icon(
                v.paused
                    ? Icons.pause_rounded
                    : v.ended
                    ? Icons.alarm_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.ended
                        ? (v.package && v.remaining > 0
                              ? 'Dihentikan · sisa paket'
                              : 'Waktu habis')
                        : v.package
                        ? 'Sisa waktu'
                        : 'Waktu main',
                    style: AppText.sub.copyWith(color: Colors.white70),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Fmt.clock(v.timer),
                      style: AppText.moneyBig.copyWith(
                        fontSize: 32,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    'Tagihan ${Fmt.rupiah(v.total)}',
                    style: AppText.money.copyWith(
                      fontSize: 15,
                      color: AppColors.primary,
                    ),
                  ),
                  if (session.prepaid)
                    Text(
                      (session.amountDue ?? 0) > 0
                          ? 'Kurang ${Fmt.rupiah(session.amountDue!)}'
                          : 'Lunas dibayar di muka',
                      style: AppText.bold.copyWith(
                        fontSize: 13,
                        color: (session.amountDue ?? 0) > 0
                            ? AppColors.warning
                            : AppColors.mint,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.s);
  final PlaySession s;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Live(
      every: const Duration(seconds: 5),
      builder: (_, now) => Column(
        children: [
          InfoRow('No. sesi', s.number),
          InfoRow('Mode', s.isPackage ? 'Paket · ${s.packageName}' : 'Argo'),
          InfoRow('Mulai', Fmt.dateTime(s.startedAt)),
          if (s.isPackage && s.status == 'running')
            InfoRow(
              'Perkiraan selesai',
              Fmt.time(now.add(Duration(seconds: s.liveRemaining(now) ?? 0))),
            ),
          if (s.status == 'paused')
            InfoRow(
              'Dijeda sejak',
              s.pausedAt == null ? '-' : Fmt.time(s.pausedAt!),
            ),
          if (s.endedAt != null) InfoRow('Berhenti', Fmt.time(s.endedAt!)),
          InfoRow('Tarif', '${Fmt.rupiah(s.pricePerHour)}/jam'),
          if (s.activeRateName.isNotEmpty)
            InfoRow(
              'Tarif berlaku',
              '${s.activeRateName} · ${Fmt.rupiah(s.currentPricePerHour)}/jam',
            ),
          if (s.isPackage) InfoRow('Total paket', Fmt.minutes(s.bookedMinutes)),
          if (s.prepaid)
            InfoRow(
              'Pembayaran',
              'Di muka · sudah dibayar ${Fmt.rupiah(s.paidAmount)}',
            ),
          InfoRow('Pelanggan', s.customerName.isEmpty ? '-' : s.customerName),
          if (s.note.isNotEmpty) InfoRow('Catatan', s.note),
        ],
      ),
    ),
  );
}

(IconData, Color) _eventVisual(String type) => switch (type) {
  'start' || 'resume' => (Icons.play_arrow_rounded, AppColors.success),
  'extend' => (Icons.more_time_rounded, AppColors.primary),
  'pause' => (Icons.pause_rounded, AppColors.warning),
  'stop' => (Icons.stop_rounded, AppColors.danger),
  'timeup' => (Icons.alarm_rounded, AppColors.danger),
  'warning' => (Icons.warning_amber_rounded, AppColors.warning),
  'move' => (Icons.swap_horiz_rounded, AppColors.info),
  'order' => (Icons.local_cafe_outlined, AppColors.purple),
  'order_removed' => (Icons.close_rounded, AppColors.muted),
  'paid' || 'prepaid' => (
    Icons.account_balance_wallet_outlined,
    AppColors.success,
  ),
  'cancel' => (Icons.delete_outline_rounded, AppColors.danger),
  'outage' => (Icons.bolt_rounded, AppColors.warning),
  _ => (Icons.info_outline_rounded, AppColors.sub),
};

class _Timeline extends StatelessWidget {
  const _Timeline(this.events);
  final List<SessionEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Text('Belum ada kejadian.', style: AppText.sub);
    }
    return Column(
      spacing: 12,
      children: [
        for (final e in events)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: _eventVisual(e.type).$2.withValues(alpha: .12),
                child: Icon(
                  _eventVisual(e.type).$1,
                  size: 16,
                  color: _eventVisual(e.type).$2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.message, style: AppText.bold.copyWith(fontSize: 13)),
                    Text(
                      [
                        Fmt.time(e.createdAt),
                        if (e.userName.isNotEmpty) e.userName,
                      ].join(' · '),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
