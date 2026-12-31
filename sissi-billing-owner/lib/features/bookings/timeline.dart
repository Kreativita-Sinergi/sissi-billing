import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/bookings/booking_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';

const _hourW = 76.0;
const _rowH = 54.0;
const _headerH = 36.0;
const _labelW = 98.0;
const _width = scheduleHours * _hourW;

/// Jadwal harian per stasiun: blok booking, sesi yang sedang berjalan, dan
/// garis "sekarang". Ketuk slot kosong untuk memesan setengah jam itu.
class Timeline extends StatefulWidget {
  const Timeline({
    required this.date,
    required this.stations,
    required this.bookings,
    required this.now,
    required this.onSlot,
    required this.onOpen,
    super.key,
  });
  final DateTime date;
  final List<Station> stations;
  final List<Booking> bookings;
  final DateTime now;
  final void Function(String stationId, DateTime start) onSlot;
  final ValueChanged<Booking> onOpen;

  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline> {
  late final _scroll = ScrollController(initialScrollOffset: _target());

  DateTime get _origin => DateTime(
    widget.date.year,
    widget.date.month,
    widget.date.day,
    firstHour,
  );

  double _x(DateTime t) => t.difference(_origin).inSeconds / 3600 * _hourW;

  /// Hari ini: mulai satu jam sebelum sekarang. Hari lain: booking pertama.
  double _target() {
    final today = startOfDay(widget.now.toLocal()) == widget.date;
    final t = today
        ? widget.now
        : widget.bookings.where((b) => b.isActive).firstOrNull?.startAt;
    return t == null ? 0 : (_x(t) - _hourW).clamp(0, _width - _hourW * 3);
  }

  @override
  void didUpdateWidget(Timeline old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date && _scroll.hasClients) {
      _scroll.jumpTo(min(_target(), _scroll.position.maxScrollExtent));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.stations;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: _headerH + rows.length * _rowH,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: _labelW,
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: AppColors.line)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: _headerH),
                  for (final s in rows) _Label(s),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: _width, child: _canvas(rows)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _canvas(List<Station> rows) {
    final nowX = _x(widget.now);
    return Stack(
      children: [
        // Waktu yang sudah lewat diredupkan.
        if (nowX > 0)
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            width: min(nowX, _width),
            child: ColoredBox(
              color: AppColors.surfaceAlt.withValues(alpha: .6),
            ),
          ),
        for (var h = 0; h < scheduleHours; h++) ...[
          for (final half in [0, 1])
            if (h + half > 0)
              Positioned(
                top: half == 0 ? 0 : _headerH,
                bottom: 0,
                left: (h + half / 2) * _hourW,
                width: 1,
                child: ColoredBox(
                  color: AppColors.line.withValues(alpha: half == 0 ? 1 : .5),
                ),
              ),
          Positioned(
            left: h * _hourW + 6,
            top: 10,
            child: Text(
              '${((firstHour + h) % 24).toString().padLeft(2, '0')}:00',
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.sub,
              ),
            ),
          ),
        ],
        // Booking batal di bawah baris slot: slotnya bisa dipesan lagi.
        for (final (i, s) in rows.indexed)
          for (final b in widget.bookings)
            if (b.stationId == s.id && b.isReleased) _booking(b, i),
        for (final (i, s) in rows.indexed)
          Positioned(
            key: ValueKey('slot-${s.id}'),
            top: _headerH + i * _rowH,
            left: 0,
            right: 0,
            height: _rowH,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _pick(s, d.localPosition.dx),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
              ),
            ),
          ),
        for (final (i, s) in rows.indexed)
          if (s.session != null) _session(s.session!, i),
        for (final (i, s) in rows.indexed)
          for (final b in widget.bookings)
            // Yang sudah check-in & masih main cukup tampil sebagai blok sesi.
            if (b.stationId == s.id &&
                !b.isReleased &&
                !(b.status == 'checked_in' &&
                    b.sessionId != null &&
                    b.sessionId == s.session?.id))
              _booking(b, i),
        if (nowX >= 0 && nowX <= _width) ...[
          Positioned(
            left: nowX - 1,
            top: 24,
            bottom: 0,
            width: 2,
            child: const IgnorePointer(
              child: ColoredBox(color: AppColors.danger),
            ),
          ),
          Positioned(
            left: nowX - 21,
            top: 8,
            width: 42,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                Fmt.time(widget.now),
                style: AppText.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _pick(Station s, double x) {
    final start = _origin.add(Duration(minutes: x ~/ (_hourW / 2) * 30));
    final limit = widget.now.subtract(const Duration(minutes: 30));
    if (!start.isBefore(limit)) widget.onSlot(s.id, start);
  }

  Widget _block({
    required int row,
    required DateTime start,
    required DateTime end,
    required Widget child,
    required BoxDecoration decoration,
    VoidCallback? onTap,
  }) {
    final left = _x(start).clamp(0.0, _width);
    final width = _x(end).clamp(0.0, _width) - left;
    if (width < 4) return const SizedBox.shrink();
    final box = Container(
      decoration: decoration.copyWith(borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.hardEdge,
      alignment: Alignment.centerLeft,
      // Tulisan menempel di tepi kiri layar gulir supaya tetap terbaca.
      child: AnimatedBuilder(
        animation: _scroll,
        builder: (_, child) => Padding(
          padding: EdgeInsets.only(
            left:
                6 +
                ((_scroll.hasClients ? _scroll.offset : 0) - left).clamp(
                  0.0,
                  max(0, width - 70),
                ),
          ),
          child: child,
        ),
        child: child,
      ),
    );
    return Positioned(
      left: left,
      width: width,
      top: _headerH + row * _rowH + 6,
      height: _rowH - 11,
      child: onTap == null
          ? IgnorePointer(child: box)
          : GestureDetector(onTap: onTap, child: box),
    );
  }

  Widget _session(PlaySession s, int row) {
    final tone = statusTone(s.status);
    final state = switch (s.status) {
      'paused' => 'Dijeda',
      'ended' => 'Waktu habis',
      _ => '',
    };
    final label = s.customerName.isEmpty
        ? (state.isEmpty ? 'Sedang main' : state)
        : [
            s.customerName,
            if (state.isNotEmpty) state.toLowerCase(),
          ].join(' · ');
    final fill = tone.fg.withValues(alpha: .15);
    return _block(
      row: row,
      start: s.startedAt,
      end: sessionEnd(s, widget.now),
      decoration: BoxDecoration(
        color: s.isPackage ? fill : null,
        // Argo: tanpa batas waktu, jadi ujungnya memudar.
        gradient: s.isPackage
            ? null
            : LinearGradient(
                colors: [fill, fill, fill.withValues(alpha: 0)],
                stops: const [0, .75, 1],
              ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.caption.copyWith(
          fontWeight: FontWeight.w800,
          color: tone.fg,
        ),
      ),
    );
  }

  Widget _booking(Booking b, int row) {
    final color = b.isActive
        ? Colors.white
        : b.isReleased
        ? AppColors.muted
        : AppColors.success;
    return _block(
      row: row,
      start: b.startAt,
      end: b.startAt.add(Duration(minutes: b.durationMinutes)),
      onTap: () => widget.onOpen(b),
      decoration: b.isActive
          ? const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primaryDeep],
              ),
            )
          : BoxDecoration(color: color.withValues(alpha: .15)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            b.customerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              decoration: b.isReleased ? TextDecoration.lineThrough : null,
            ),
          ),
          Text(
            '${Fmt.time(b.startAt)}–${Fmt.time(b.endAt)}${b.packageName.isEmpty ? '' : ' · ${b.packageName}'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(fontSize: 10.5, color: color),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.s);
  final Station s;

  @override
  Widget build(BuildContext context) => Container(
    height: _rowH,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      spacing: 8,
      children: [
        Tooltip(
          message: statusLabel(s.status),
          child: CircleAvatar(
            radius: 4,
            backgroundColor: s.status == 'idle'
                ? AppColors.primary
                : statusTone(s.status).fg,
          ),
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bold.copyWith(fontSize: 13),
              ),
              Text(s.consoleType, style: AppText.caption, maxLines: 1),
            ],
          ),
        ),
      ],
    ),
  );
}
