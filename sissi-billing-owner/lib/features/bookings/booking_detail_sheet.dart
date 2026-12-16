import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/bookings/booking_form_sheet.dart';
import 'package:sissi_billing_owner/features/bookings/booking_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Rincian booking: check-in, ubah, batalkan, tandai tidak datang.
Future<void> showBookingDetail(BuildContext context, Booking b) async {
  final edit = await showSheet<bool>(context, (_) => _BookingDetail(b));
  if (edit == true && context.mounted) {
    await showBookingForm(context, booking: b);
  }
}

class _BookingDetail extends ConsumerStatefulWidget {
  const _BookingDetail(this.b);
  final Booking b;

  @override
  ConsumerState<_BookingDetail> createState() => _BookingDetailState();
}

class _BookingDetailState extends ConsumerState<_BookingDetail> {
  /// Aksi yang sedang dikirim.
  String? _busy;

  Booking get b => widget.b;

  Future<void> _run(String action, void Function(Object? data) onDone) async {
    setState(() => _busy = action);
    try {
      final data = await ref
          .read(apiProvider)
          .post('/bookings/${b.id}/$action');
      if (!mounted) return;
      onDone(data);
      ref.read(refreshSignal('bookings').notifier).bump();
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error(
        action == 'checkin' ? 'Gagal check-in' : 'Gagal',
        e.message,
      );
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _checkIn() => _run('checkin', (data) {
    final st = Station.fromJson((data! as Map).cast());
    final realtime = ref.read(realtimeProvider.notifier)..apply(st);
    unawaited(realtime.refresh());
    Toast.success(
      '${b.customerName} mulai main di ${st.name}',
      'Layar TV sudah terbuka.',
    );
  });

  Future<void> _cancel() async {
    final ok = await confirm(
      context,
      title: 'Batalkan booking?',
      message: 'Slot ${b.stationName} jadi kosong lagi.',
      danger: true,
      confirmLabel: 'Batalkan',
    );
    if (!ok || !mounted) return;
    await _run(
      'cancel',
      (_) => Toast.success('Booking ${b.customerName} dibatalkan'),
    );
  }

  Future<void> _noShow() => _run(
    'no-show',
    (_) => Toast.success('${b.customerName} ditandai tidak datang'),
  );

  @override
  Widget build(BuildContext context) {
    final station = ref.watch(
      realtimeProvider.select((s) => s.stations[b.stationId]),
    );
    final hold = ref.watch(settingsProvider).value?.bookingHoldMinutes ?? 0;
    final session = station?.session;
    final idle = _busy == null;
    return AppSheet(
      title: b.customerName.isEmpty ? b.stationName : b.customerName,
      subtitle:
          '${b.stationName} · ${Fmt.dayShort(b.startAt)} ${Fmt.time(b.startAt)}–${Fmt.time(b.endAt)}',
      icon: Icons.calendar_month_outlined,
      tone: b.isReleased ? Tone.neutral : bookingTone(b.status),
      actions: [
        if (b.isActive)
          AppButton(
            session != null ? 'Stasiun masih dipakai' : 'Check-in & mulai',
            icon: Icons.play_arrow_rounded,
            loading: _busy == 'checkin',
            onPressed: session != null || !idle ? null : _checkIn,
          ),
      ],
      child: Live(
        every: const Duration(seconds: 15),
        builder: (context, now) {
          final toStart = b.startAt.difference(now).inMinutes;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pill(
                    bookingStatusLabel(b.status),
                    tone: bookingTone(b.status),
                  ),
                  if (b.isActive)
                    Pill(
                      toStart > 0
                          ? 'Mulai ${Fmt.minutes(toStart)} lagi'
                          : 'Terlambat ${Fmt.minutes(-toStart)}',
                      tone: toStart > 0 ? Tone.info : Tone.warning,
                      dot: toStart <= 0,
                    ),
                  if (b.memberId != null)
                    const Pill('Member', tone: Tone.purple),
                  if (station != null && station.consoleType.isNotEmpty)
                    Pill(station.consoleType),
                ],
              ),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  children: [
                    InfoRow(
                      'Durasi',
                      b.packageName.isEmpty
                          ? Fmt.minutes(b.durationMinutes)
                          : '${b.packageName} (${Fmt.minutes(b.durationMinutes)})',
                    ),
                    if (b.phone.isNotEmpty) InfoRow('No. HP', b.phone),
                    if (b.memberId != null)
                      const InfoRow('Member', 'Ya, bisa bayar pakai saldo'),
                    if (b.note.isNotEmpty) InfoRow('Catatan', b.note),
                    InfoRow(
                      'Dibuat oleh',
                      '${b.createdBy} · ${Fmt.dateTime(b.createdAt)}',
                    ),
                  ],
                ),
              ),
              if (b.isActive) ...[
                if (session != null)
                  NoticeBox(
                    '${station!.name} masih dipakai ${session.customerName.isEmpty ? 'pelanggan lain' : session.customerName}. Selesaikan atau pindahkan sesinya dulu sebelum check-in.',
                    tone: Tone.warning,
                    icon: Icons.info_outline_rounded,
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      'Ubah',
                      icon: Icons.edit_outlined,
                      kind: ButtonKind.outline,
                      small: true,
                      onPressed: idle
                          ? () => Navigator.pop(context, true)
                          : null,
                    ),
                    if (toStart < 0)
                      AppButton(
                        'Tandai tidak datang',
                        icon: Icons.person_off_outlined,
                        kind: ButtonKind.outline,
                        small: true,
                        loading: _busy == 'no-show',
                        onPressed: idle ? _noShow : null,
                      ),
                    AppButton(
                      'Batalkan',
                      icon: Icons.event_busy_outlined,
                      kind: ButtonKind.dangerSoft,
                      small: true,
                      loading: _busy == 'cancel',
                      onPressed: idle ? _cancel : null,
                    ),
                  ],
                ),
                Text(
                  hold > 0
                      ? 'Dilepas otomatis bila belum datang ${Fmt.minutes(hold)} setelah jam mulai.'
                      : 'Booking yang tidak datang otomatis dilepas setelah masa tunggu.',
                  style: AppText.caption,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
