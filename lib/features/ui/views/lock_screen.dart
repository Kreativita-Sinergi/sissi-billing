import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/calls/call_controller.dart';
import 'package:sissi_billing_pc/features/calls/order_message.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/lock_policy.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/device/models/session_clock.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';
import 'package:sissi_billing_pc/features/ui/views/notice_card.dart';
import 'package:sissi_billing_pc/shared/motion.dart';
import 'package:sissi_billing_pc/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_pc/shared/widgets/design_canvas.dart';
import 'package:sissi_billing_pc/shared/widgets/pc_widgets.dart';

/// Layar kunci penuh. Ukuran ditulis untuk kanvas 1920 lebar.
class LockScreen extends ConsumerWidget {
  const LockScreen({required this.decision, super.key});
  final LockDecision decision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(pcControllerProvider);
    final notice = ref.watch(activeNoticeProvider);
    final pairing = decision.screen == PcScreen.pairing;

    return Scaffold(
      body: DesignCanvas(
        background: const _Backdrop(),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(72, 56, 72, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(view: view),
                  Expanded(
                    child: pairing
                        ? _PairingBody(view: view)
                        : _LockedBody(view: view, reason: decision.reason),
                  ),
                  _Footer(view: view),
                ],
              ),
            ),
            if (notice != null)
              Positioned(
                top: 150,
                left: 0,
                right: 0,
                child: Center(
                  child: SizedBox(
                    width: 820,
                    child: NoticeCard(notice: notice, scale: 1.6),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.7, -0.9),
          radius: 1.4,
          colors: [
            AppColors.orange.withValues(alpha: 0.16),
            AppColors.bg,
            AppColors.bg,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.view});
  final PcViewState view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final clock = view.clock;
    final wall = clock?.wallNow(now) ?? now;
    final business = view.device?.businessName ?? '';
    return Row(
      children: [
        const BrandLogo(height: 52),
        if (business.isNotEmpty) ...[
          Container(
            width: 2,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            color: AppColors.outline,
          ),
          Flexible(
            child: Text(
              business,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
        const Spacer(),
        StatusChip(
          label: linkLabel(view.link),
          color: linkColor(view.link),
          icon: view.link == LinkStatus.online
              ? Icons.wifi_rounded
              : Icons.wifi_off_rounded,
          scale: 1.5,
        ),
        const SizedBox(width: 36),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatClock(wall),
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                height: 1,
                fontFeatures: tabular,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              formatLongDate(wall),
              style: const TextStyle(fontSize: 20, color: AppColors.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _PairingBody extends StatelessWidget {
  const _PairingBody({required this.view});
  final PcViewState view;

  @override
  Widget build(BuildContext context) {
    final code = view.pairCode;
    final hasCode = code != null && code.isNotEmpty;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pasangkan PC ini',
            style: TextStyle(fontSize: 72, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          Text(
            hasCode
                ? 'Di aplikasi kasir buka Perangkat → Pasangkan, lalu masukkan kode ini.'
                : (view.error ?? 'Menghubungkan ke server…'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, color: AppColors.textMuted),
          ),
          const SizedBox(height: 56),
          if (hasCode)
            PairCodeDisplay(code: code)
          else
            const WaitingDots(size: 22),
          const SizedBox(height: 56),
          if (hasCode)
            Text(
              view.device?.deviceName.isNotEmpty ?? false
                  ? 'Nama perangkat: ${view.device!.deviceName}'
                  : 'Kode berganti bila PC didaftarkan ulang.',
              style: const TextStyle(fontSize: 22, color: AppColors.textFaint),
            ),
        ],
      ),
    );
  }
}

Color _reasonColor(LockReason r) => switch (r) {
  LockReason.idle => AppColors.orange,
  LockReason.paused => AppColors.paused,
  LockReason.timeUp || LockReason.kasirLock => AppColors.ended,
  LockReason.offlineGraceOver => AppColors.paused,
  _ => AppColors.textMuted,
};

IconData _reasonIcon(LockReason r) => switch (r) {
  LockReason.idle => Icons.power_settings_new_rounded,
  LockReason.maintenance => Icons.build_rounded,
  LockReason.paused => Icons.pause_circle_rounded,
  LockReason.timeUp => Icons.timer_off_rounded,
  LockReason.kasirLock => Icons.lock_rounded,
  LockReason.offlineGraceOver => Icons.wifi_off_rounded,
  _ => Icons.lock_rounded,
};

String _reasonMessage(LockReason r, DeviceState device, Station station) {
  return switch (r) {
    LockReason.idle =>
      device.idleMessage.trim().isNotEmpty
          ? device.idleMessage.trim()
          : 'Silakan ke kasir untuk mulai bermain.',
    LockReason.maintenance =>
      station.note.trim().isNotEmpty
          ? station.note.trim()
          : 'PC ini sedang dirawat. Silakan pilih PC lain.',
    LockReason.paused =>
      'Sesi dijeda kasir. Waktu tidak berjalan selama dijeda.',
    LockReason.timeUp => 'Silakan ke kasir untuk membayar atau menambah waktu.',
    LockReason.kasirLock => 'PC ini dikunci oleh kasir.',
    LockReason.offlineGraceOver =>
      'Koneksi ke server terputus. PC terbuka lagi otomatis begitu tersambung.',
    _ => '',
  };
}

class _LockedBody extends ConsumerWidget {
  const _LockedBody({required this.view, required this.reason});
  final PcViewState view;
  final LockReason reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = view.device!;
    final station = view.station!;
    final session = station.session;
    final color = _reasonColor(reason);
    final canCall =
        view.link == LinkStatus.online && reason != LockReason.maintenance;
    final sending = ref.watch(callControllerProvider);

    Widget name = Text(
      station.name.isEmpty ? device.deviceName : station.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 168,
        fontWeight: FontWeight.w800,
        height: 1,
        letterSpacing: -4,
      ),
    );
    if (!Motion.reduced(context) && reason == LockReason.idle) {
      name = name
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(
            duration: 3200.ms,
            delay: 2400.ms,
            color: AppColors.orangeSoft.withValues(alpha: 0.6),
          );
    }

    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                station.consoleType.isEmpty
                    ? 'PC'
                    : station.consoleType.toUpperCase(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                  color: AppColors.textFaint,
                ),
              ),
              const SizedBox(height: 8),
              name,
              const SizedBox(height: 32),
              StatusChip(
                label: lockTitle(reason),
                color: color,
                icon: _reasonIcon(reason),
                scale: 2,
              ),
              const SizedBox(height: 28),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Text(
                  _reasonMessage(reason, device, station),
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.35,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (station.nextBooking != null) ...[
                const SizedBox(height: 28),
                _BookingNote(booking: station.nextBooking!, view: view),
              ],
              if (canCall) ...[
                const SizedBox(height: 44),
                SizedBox(
                  height: 72,
                  child: FilledButton.icon(
                    onPressed: sending
                        ? null
                        : () =>
                              ref.read(callControllerProvider.notifier).help(),
                    icon: const Icon(Icons.support_agent_rounded, size: 30),
                    label: Text(
                      sending ? 'Mengirim…' : 'Panggil kasir',
                      style: const TextStyle(fontSize: 26),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 64),
        SizedBox(
          width: 620,
          child: session != null
              ? _BillCard(view: view, session: session)
              : _RateCard(device: device, station: station),
        ),
      ],
    );
  }
}

class _BookingNote extends StatelessWidget {
  const _BookingNote({required this.booking, required this.view});
  final BookingBrief booking;
  final PcViewState view;

  @override
  Widget build(BuildContext context) {
    final clock = view.clock;
    DateTime wall(DateTime t) => clock?.wall(t) ?? t.toLocal();
    final who = booking.customerName.isEmpty
        ? ''
        : ' a.n. ${booking.customerName}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.event_rounded, color: AppColors.paused, size: 28),
        const SizedBox(width: 12),
        Text(
          'Dipesan ${formatClock(wall(booking.startAt))}–'
          '${formatClock(wall(booking.endAt))}$who',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: AppColors.paused,
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.bgRaised.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.5,
              color: AppColors.textFaint,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

/// Tarif & paket untuk PC kosong.
class _RateCard extends StatelessWidget {
  const _RateCard({required this.device, required this.station});
  final DeviceState device;
  final Station station;

  @override
  Widget build(BuildContext context) {
    final packages = packagesFor(device.packages, station.consoleType);
    final discounted =
        station.basePricePerHour > 0 &&
        station.pricePerHour < station.basePricePerHour;
    return _Card(
      title: 'Tarif',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatRupiah(station.pricePerHour),
                    style: const TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: AppColors.orangeSoft,
                      fontFeatures: tabular,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 10, bottom: 6),
                child: Text(
                  '/ jam',
                  style: TextStyle(fontSize: 24, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          if (station.activeRateName.isNotEmpty || discounted) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (station.activeRateName.isNotEmpty)
                  StatusChip(
                    label: station.activeRateName,
                    color: AppColors.running,
                    icon: Icons.local_offer_rounded,
                    scale: 1.3,
                  ),
                if (discounted) ...[
                  const SizedBox(width: 14),
                  Text(
                    formatRupiah(station.basePricePerHour),
                    style: const TextStyle(
                      fontSize: 22,
                      color: AppColors.textFaint,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (packages.isNotEmpty) ...[
            const SizedBox(height: 28),
            const Divider(color: AppColors.outline, height: 1),
            const SizedBox(height: 20),
            for (final p in packages.take(5))
              MoneyRow(label: p.name, amount: p.price, fontSize: 24),
            if (packages.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '+${packages.length - 5} paket lain di kasir',
                  style: const TextStyle(
                    fontSize: 20,
                    color: AppColors.textFaint,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Rincian sesi yang terkunci (dijeda / habis / dikunci kasir).
class _BillCard extends ConsumerWidget {
  const _BillCard({required this.view, required this.session});
  final PcViewState view;
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final clock = SessionClock(
      session: session,
      receivedAt: view.receivedAt ?? now,
    );
    final played = clock.playedSeconds(now);
    final remaining = clock.remainingSeconds(now);
    return _Card(
      title: session.isPackage
          ? 'Paket ${session.rentalLabel(view.device?.packages ?? const [])}'
          : 'Argo',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            formatHms(remaining ?? played),
            style: const TextStyle(
              fontSize: 76,
              fontWeight: FontWeight.w800,
              height: 1,
              fontFeatures: tabular,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            remaining != null ? 'sisa waktu' : 'durasi main',
            style: const TextStyle(fontSize: 20, color: AppColors.textMuted),
          ),
          const SizedBox(height: 28),
          const Divider(color: AppColors.outline, height: 1),
          const SizedBox(height: 16),
          MoneyRow(
            label: 'Sewa',
            amount: clock.estimatedRental(now),
            fontSize: 24,
          ),
          if (session.fnbAmount > 0)
            MoneyRow(
              label: 'Makanan & minuman',
              amount: session.fnbAmount,
              fontSize: 24,
            ),
          const SizedBox(height: 8),
          MoneyRow(
            label: 'Total',
            amount: clock.estimatedTotal(now),
            strong: true,
            fontSize: 26,
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.view});
  final PcViewState view;

  @override
  Widget build(BuildContext context) {
    final server = view.serverUrl;
    final parts = [
      if (view.device?.deviceName.isNotEmpty ?? false) view.device!.deviceName,
      if (server != null) displayServer(server),
    ];
    return Text(
      parts.join('   ·   '),
      style: const TextStyle(fontSize: 18, color: AppColors.textFaint),
    );
  }
}
