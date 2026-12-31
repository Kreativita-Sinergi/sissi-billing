import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/monitor/checkout.dart';
import 'package:sissi_billing_owner/features/monitor/extend_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/features/monitor/start_sheet.dart';
import 'package:sissi_billing_owner/features/monitor/station_detail.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Kartu stasiun; [compact] = tampilan Ringkas (satu baris + tombol).
class StationCard extends ConsumerWidget {
  const StationCard({
    required this.station,
    required this.warnSeconds,
    required this.quickPackages,
    this.compact = false,
    super.key,
  });
  final Station station;
  final int warnSeconds;
  final List<RentalPackage> quickPackages;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = station;
    final ended = s.status == 'ended';
    final next = s.nextBooking;
    return AppCard(
      onTap: () => showStationDetail(context, s.id),
      padding: EdgeInsets.all(compact ? 10 : 12),
      borderColor: ended
          ? AppColors.danger.withValues(alpha: .55)
          : AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compact)
            _CompactHead(s, warnSeconds)
          else ...[
            _Head(s),
            const SizedBox(height: 12),
            if (s.session != null)
              _SessionBody(s.session!, warnSeconds)
            else
              _IdleBody(s),
            if (next != null)
              Live(
                every: const Duration(seconds: 30),
                builder: (_, now) => !s.bookingSoon(now)
                    ? const SizedBox()
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: NoticeBox(
                          'Booking ${Fmt.time(next.startAt)} · ${next.customerName}',
                          icon: Icons.calendar_month_outlined,
                        ),
                      ),
              ),
            if (s.iotEnabled) ...[
              const SizedBox(height: 10),
              PowerRow(s),
            ],
          ],
          SizedBox(height: compact ? 8 : 12),
          StationActions(station: s, quickPackages: quickPackages),
        ],
      ),
    );
  }
}

/// Nyala / mati daya IoT.
class PowerRow extends ConsumerWidget {
  const PowerRow(this.station, {super.key});
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.read(monitorActionsProvider.notifier);
    return Row(
      spacing: 8,
      children: [
        const Icon(Icons.bolt_rounded, size: 18, color: AppColors.primary),
        const Expanded(child: Text('Daya IoT', style: AppText.sub)),
        AppButton(
          'Nyala',
          small: true,
          icon: Icons.power_settings_new_rounded,
          kind: ButtonKind.outline,
          onPressed: () => a.power(station, on: true),
        ),
        AppButton(
          'Mati',
          small: true,
          icon: Icons.power_settings_new_rounded,
          kind: ButtonKind.dangerSoft,
          onPressed: () => a.power(station, on: false),
        ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.s);
  final Station s;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 4),
            Row(
              spacing: 6,
              children: [
                ConsoleChip(s.consoleType),
                Flexible(child: StatusPill(s.status)),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      DeviceBadge(s),
    ],
  );
}

String _rateText(Station s) =>
    '${Fmt.rupiah(s.pricePerHour)}/jam · ${s.hasSpecialRate ? s.activeRateName : s.ratePlanName}';

class _IdleBody extends StatelessWidget {
  const _IdleBody(this.s);
  final Station s;

  @override
  Widget build(BuildContext context) {
    final st = s.idleState;
    final noun = deviceNoun(s.kind);
    final seen = s.device?.lastSeenAt;
    return Row(
      children: [
        IconTile(
          st.icon,
          size: 52,
          tone: st.offline
              ? Tone.danger
              : st.ready
              ? Tone.primary
              : Tone.neutral,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                st.label,
                style: AppText.title.copyWith(
                  color: st.offline ? AppColors.danger : AppColors.ink,
                ),
              ),
              Text(
                _rateText(s),
                style: AppText.sub.copyWith(
                  color: s.hasSpecialRate ? AppColors.purple : AppColors.sub,
                  fontWeight: s.hasSpecialRate ? FontWeight.w700 : null,
                ),
              ),
              if (st.offline)
                Text(
                  '${s.isPc ? 'Nyalakan PC & cek kabel LAN-nya' : 'Nyalakan TV & cek Wi-Fi-nya'}'
                  '${seen == null ? '' : ' · terakhir ${Fmt.ago(seen)}'}',
                  style: AppText.caption,
                )
              else if (s.device == null && s.status != 'maintenance')
                GestureDetector(
                  onTap: () => context.go('/perangkat'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Pasangkan $noun di Perangkat →',
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionBody extends StatelessWidget {
  const _SessionBody(this.session, this.warnSeconds);
  final PlaySession session;
  final int warnSeconds;

  @override
  Widget build(BuildContext context) => Live(
    builder: (_, now) {
      final v = LiveView(session, now, warnSeconds);
      final price = session.currentPricePerHour > 0
          ? session.currentPricePerHour
          : session.pricePerHour;
      final fnb = orderCount(session);
      final rate = session.activeRateName;
      final end = !v.package || v.ended
          ? null
          : v.paused
          ? 'Sisa ${Fmt.duration(v.remaining)}'
          : 'Selesai ${Fmt.time(now.add(Duration(seconds: v.remaining)))}';
      return Row(
        children: [
          ProgressRing(
            value: v.ring,
            size: 104,
            color: v.color,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  Fmt.clock(v.timer),
                  style: AppText.money.copyWith(
                    fontSize: 17,
                    color: v.ended || v.low ? AppColors.danger : AppColors.ink,
                  ),
                ),
                Text(v.caption, style: AppText.caption.copyWith(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                if (session.customerName.isNotEmpty)
                  Text(
                    session.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bold,
                  ),
                Text(
                  v.package
                      ? session.packageName
                      : 'Argo ${Fmt.rupiah(price)}/jam${rate.isEmpty ? '' : ' · $rate'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.sub.copyWith(
                    color: !v.package && rate.isNotEmpty
                        ? AppColors.purple
                        : AppColors.sub,
                  ),
                ),
                Text(
                  ['Mulai ${Fmt.time(session.startedAt)}', ?end].join(' · '),
                  style: AppText.caption,
                ),
                const SizedBox(height: 4),
                Text(
                  fnb > 0 ? 'Tagihan · $fnb F&B' : 'Tagihan',
                  style: AppText.caption,
                ),
                Text(
                  Fmt.rupiah(v.total),
                  style: AppText.money.copyWith(fontSize: 18),
                ),
                if (session.prepaid) PaidPill(session),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _CompactHead extends StatelessWidget {
  const _CompactHead(this.s, this.warnSeconds);
  final Station s;
  final int warnSeconds;

  @override
  Widget build(BuildContext context) {
    final session = s.session;
    final next = s.nextBooking;
    final device = s.device;
    return Row(
      children: [
        Container(
          width: 5,
          height: 40,
          decoration: BoxDecoration(
            color: s.statusColor,
            borderRadius: BorderRadius.circular(9),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: device == null
                          ? AppColors.lineStrong
                          : device.online
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ),
                  Text(s.consoleType, style: AppText.caption),
                ],
              ),
              Text(
                session != null
                    ? [
                        if (session.customerName.isNotEmpty)
                          session.customerName,
                        if (session.isPackage) session.packageName else 'Argo',
                        if (orderCount(session) > 0)
                          '${orderCount(session)} F&B',
                      ].join(' · ')
                    : next != null
                    ? 'Booking ${Fmt.time(next.startAt)} · ${next.customerName}'
                    : s.idleState.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.sub.copyWith(
                  color: session == null && next != null
                      ? AppColors.info
                      : AppColors.sub,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (session != null)
          Live(
            builder: (_, now) {
              final v = LiveView(session, now, warnSeconds);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    v.ended ? 'Waktu habis' : Fmt.clock(v.timer),
                    style: AppText.money.copyWith(
                      fontSize: 15,
                      color: v.textColor,
                    ),
                  ),
                  Text(
                    Fmt.rupiah(v.total),
                    style: AppText.money.copyWith(fontSize: 13),
                  ),
                ],
              );
            },
          )
        else
          Text(
            '${Fmt.rupiah(s.pricePerHour)}/jam',
            style: AppText.sub.copyWith(
              color: s.hasSpecialRate ? AppColors.purple : AppColors.sub,
              fontWeight: s.hasSpecialRate ? FontWeight.w700 : null,
            ),
          ),
      ],
    );
  }
}

/// Tombol cepat di kartu, sesuai keadaan sesi.
class StationActions extends ConsumerWidget {
  const StationActions({
    required this.station,
    required this.quickPackages,
    super.key,
  });
  final Station station;
  final List<RentalPackage> quickPackages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = station;
    final busy = ref.watch(
      monitorActionsProvider.select((b) => b.contains(s.id)),
    );
    final a = ref.read(monitorActionsProvider.notifier);
    final session = s.session;
    final prepay = ref.watch(
      settingsProvider.select((v) => v.value?.prepayPackages ?? false),
    );
    void start() => showSheet<void>(context, (_) => StartSheet(s));
    void extend() => showSheet<void>(context, (_) => ExtendSheet(s.id));
    Widget wide(
      String label,
      IconData icon,
      ButtonKind kind,
      VoidCallback? onPressed,
    ) => Expanded(
      child: AppButton(
        label,
        small: true,
        icon: icon,
        kind: kind,
        onPressed: busy ? null : onPressed,
      ),
    );

    final List<Widget> buttons;
    if (session == null) {
      final maintenance = s.status == 'maintenance';
      buttons = maintenance || quickPackages.isEmpty
          ? [
              wide(
                'Mulai Sesi',
                Icons.play_arrow_rounded,
                ButtonKind.primary,
                maintenance ? null : start,
              ),
            ]
          : [
              for (final (i, p) in quickPackages.indexed)
                wide(
                  Fmt.minutes(p.durationMinutes),
                  Icons.play_arrow_rounded,
                  i == 0 ? ButtonKind.primary : ButtonKind.soft,
                  () => prepay
                      ? showStartPayment(
                          context,
                          ref,
                          s,
                          lines: packageLines(p),
                          packageId: p.id,
                        )
                      : a.start(s, mode: 'package', packageId: p.id),
                ),
              Tooltip(
                message: 'Paket lain, argo, atau durasi bebas',
                child: AppButton(
                  '',
                  small: true,
                  icon: Icons.more_horiz_rounded,
                  kind: ButtonKind.outline,
                  onPressed: busy ? null : start,
                ),
              ),
            ];
    } else if (session.status == 'ended') {
      buttons = [
        if (session.isPackage)
          wide(
            'Waktu',
            Icons.more_time_rounded,
            ButtonKind.outline,
            extend,
          ),
        Expanded(
          flex: 2,
          child: AppButton(
            'Bayar ${Fmt.rupiah(session.liveDue())}',
            small: true,
            icon: Icons.account_balance_wallet_outlined,
            onPressed: busy ? null : () => showCheckout(context, ref, s),
          ),
        ),
      ];
    } else {
      buttons = [
        if (session.isPackage)
          wide('Waktu', Icons.add_rounded, ButtonKind.outline, extend),
        if (session.status == 'paused')
          wide(
            'Lanjut',
            Icons.play_arrow_rounded,
            ButtonKind.success,
            () => a.resume(s),
          )
        else
          wide(
            'Jeda',
            Icons.pause_rounded,
            ButtonKind.outline,
            () => a.pause(s),
          ),
        wide(
          'Stop',
          Icons.stop_rounded,
          ButtonKind.dangerSoft,
          () => a.stop(context, s),
        ),
      ];
    }
    return Row(spacing: 6, children: buttons);
  }
}

/// Sesi bayar di muka: lunas, atau masih ada kekurangan.
class PaidPill extends StatelessWidget {
  const PaidPill(this.session, {super.key});
  final PlaySession session;

  @override
  Widget build(BuildContext context) {
    final due = session.amountDue ?? 0;
    return due > 0
        ? Pill('Kurang ${Fmt.rupiahCompact(due)}', tone: Tone.warning)
        : const Pill('Lunas', tone: Tone.success);
  }
}
