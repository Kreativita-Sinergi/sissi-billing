import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/bookings/booking_detail_sheet.dart';
import 'package:sissi_billing_owner/features/bookings/booking_form_sheet.dart';
import 'package:sissi_billing_owner/features/bookings/booking_utils.dart';
import 'package:sissi_billing_owner/features/bookings/timeline.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class BookingsPage extends ConsumerStatefulWidget {
  const BookingsPage({super.key});

  @override
  ConsumerState<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends ConsumerState<BookingsPage> {
  /// Null = hari ini (ikut berganti lewat tengah malam).
  DateTime? _picked;

  static DateTime get _today => startOfDay(serverNow().toLocal());
  DateTime get _date => _picked ?? _today;

  void _go(DateTime d) =>
      setState(() => _picked = startOfDay(d) == _today ? null : startOfDay(d));

  Future<void> _pickDate() async {
    final first = DateTime(2024);
    final last = addDays(_today, 120);
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(first)
          ? first
          : _date.isAfter(last)
          ? last
          : _date,
      firstDate: first,
      lastDate: last,
    );
    if (d != null && mounted) _go(d);
  }

  void _create() {
    final d = _date;
    unawaited(
      showBookingForm(
        context,
        start: d == _today ? null : DateTime(d.year, d.month, d.day, 19),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
    every: const Duration(seconds: 30),
    builder: (context, now) {
      final date = _date;
      final provider = bookingsProvider(Fmt.isoDate(date));
      final stations = ref.watch(bookableStationsProvider);
      final loaded = ref.watch(realtimeProvider.select((s) => s.loaded));
      void open(Booking b) => unawaited(showBookingDetail(context, b));
      return PageBody(
        onRefresh: () =>
            ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        children: [
          SplitRow(
            flex: const [3, 1],
            children: [
              _dateBar(date),
              AppButton(
                'Booking baru',
                icon: Icons.edit_calendar_outlined,
                expand: true,
                onPressed: _create,
              ),
            ],
          ),
          AsyncView(
            value: ref.watch(provider),
            onRetry: () => ref.invalidate(provider),
            builder: (bookings) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                if (stations.isNotEmpty) ...[
                  Timeline(
                    date: date,
                    stations: stations,
                    bookings: bookings,
                    now: now,
                    onSlot: (id, start) => unawaited(
                      showBookingForm(context, stationId: id, start: start),
                    ),
                    onOpen: open,
                  ),
                  const _Legend(),
                ] else if (loaded)
                  const EmptyState(
                    icon: Icons.date_range_outlined,
                    title: 'Belum ada stasiun aktif',
                    message:
                        'Tambahkan stasiun di menu Stasiun & Tarif supaya bisa menerima booking.',
                  )
                else
                  const LoadingState(),
                _BookingList(
                  bookings,
                  now: now,
                  today: date == _today,
                  onOpen: open,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _dateBar(DateTime date) {
    final today = date == _today;
    Widget arrow(IconData icon, String label, int step) => IconButton.outlined(
      onPressed: () => _go(addDays(date, step)),
      icon: Icon(icon),
      tooltip: label,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.lineStrong),
      ),
    );
    return Row(
      spacing: 6,
      children: [
        arrow(Icons.chevron_left_rounded, 'Hari sebelumnya', -1),
        Expanded(
          child: InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(Fmt.dayLong(date), style: AppText.title),
                  ),
                  Text(
                    today ? 'Hari ini' : 'Ketuk untuk pilih tanggal',
                    style: AppText.caption.copyWith(
                      color: today ? AppColors.primaryDark : AppColors.sub,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!today)
          AppButton(
            'Hari ini',
            kind: ButtonKind.soft,
            small: true,
            onPressed: () => _go(_today),
          ),
        arrow(Icons.chevron_right_rounded, 'Hari berikutnya', 1),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Text(label, style: AppText.caption.copyWith(color: AppColors.sub)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            item(AppColors.primary, 'Booking'),
            item(AppColors.success, 'Sedang main'),
            item(AppColors.muted, 'Selesai / batal'),
            item(AppColors.danger, 'Sekarang'),
          ],
        ),
        const Text(
          'Ketuk slot kosong di jadwal untuk memesan. Booking yang tidak datang otomatis dilepas setelah masa tunggu.',
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList(
    this.bookings, {
    required this.now,
    required this.today,
    required this.onOpen,
  });
  final List<Booking> bookings;
  final DateTime now;
  final bool today;
  final ValueChanged<Booking> onOpen;

  @override
  Widget build(BuildContext context) {
    final waiting = bookings.where((b) => b.isActive).length;
    final came = bookings.where((b) => b.status == 'checked_in').length;
    return SectionCard(
      title: 'Daftar booking',
      subtitle: '$waiting menunggu · $came sudah datang',
      icon: Icons.calendar_month_outlined,
      child: bookings.isEmpty
          ? const Text(
              'Belum ada booking di tanggal ini.',
              style: AppText.sub,
            )
          : Column(
              children: [
                for (final (i, b) in bookings.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _BookingRow(
                    b,
                    relative: today && b.isActive ? _relative(b) : null,
                    onTap: () => onOpen(b),
                  ),
                ],
              ],
            ),
    );
  }

  ({String text, bool late})? _relative(Booking b) {
    if (b.endAt.isBefore(now)) return null;
    final m = b.startAt.difference(now).inMinutes;
    if (m <= 0) return (text: 'terlambat ${Fmt.minutes(-m)}', late: true);
    return m <= 180 ? (text: '${Fmt.minutes(m)} lagi', late: false) : null;
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow(this.b, {required this.onTap, this.relative});
  final Booking b;
  final ({String text, bool late})? relative;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = relative;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          spacing: 12,
          children: [
            Column(
              children: [
                Text(
                  Fmt.time(b.startAt),
                  style: AppText.money.copyWith(
                    color: b.isActive ? AppColors.ink : AppColors.sub,
                  ),
                ),
                Text(Fmt.time(b.endAt), style: AppText.caption),
              ],
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bold.copyWith(
                      color: b.isReleased ? AppColors.muted : AppColors.ink,
                      decoration: b.isReleased
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  Text(
                    [
                      b.stationName,
                      if (b.packageName.isEmpty)
                        Fmt.minutes(b.durationMinutes)
                      else
                        b.packageName,
                      if (b.memberId != null) 'Member',
                      if (b.phone.isNotEmpty) b.phone,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.sub),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                Pill(bookingStatusLabel(b.status), tone: bookingTone(b.status)),
                if (r != null)
                  Text(
                    r.text,
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: r.late ? Tone.warning.fg : AppColors.info,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
