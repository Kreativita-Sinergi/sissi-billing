import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/bookings/booking_utils.dart';
import 'package:sissi_billing_owner/features/payment/member_picker.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Booking baru (isian awal dari slot jadwal), atau ubah [booking].
Future<void> showBookingForm(
  BuildContext context, {
  Booking? booking,
  String? stationId,
  DateTime? start,
}) => showSheet<void>(context, (_) => _BookingForm(booking, stationId, start));

class _BookingForm extends ConsumerStatefulWidget {
  const _BookingForm(this.booking, this.stationId, this.start);
  final Booking? booking;
  final String? stationId;
  final DateTime? start;

  @override
  ConsumerState<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends ConsumerState<_BookingForm> {
  late final Booking? _b = widget.booking;
  late String? _station = _b?.stationId ?? widget.stationId;
  late String? _member = _b?.memberId;
  late String? _pkg = _b?.packageId;
  late int _minutes = _b?.durationMinutes ?? 120;
  late DateTime _start =
      _b?.startAt.toLocal() ?? widget.start ?? nextSlot(serverNow());
  late final _name = TextEditingController(text: _b?.customerName);
  late final _phone = TextEditingController(text: _b?.phone);
  late String _note = _b?.note ?? '';
  late bool _pickMember = _member != null;
  final _notice = GlobalKey();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _edit(VoidCallback change) => setState(() {
    _error = null;
    change();
  });

  Future<void> _pickDate() async {
    final now = serverNow();
    final min = startOfDay(now.subtract(const Duration(days: 1)));
    final max = addDays(now, 90);
    final day = startOfDay(_start);
    final d = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: day.isBefore(min) ? day : min,
      lastDate: day.isAfter(max) ? day : max,
    );
    if (d == null || !mounted) return;
    _edit(
      () => _start = DateTime(
        d.year,
        d.month,
        d.day,
        _start.hour,
        _start.minute,
      ),
    );
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
      helpText: 'Jam mulai',
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null || !mounted) return;
    _edit(
      () => _start = DateTime(
        _start.year,
        _start.month,
        _start.day,
        t.hour,
        t.minute,
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final api = ref.read(apiProvider);
    final body = {
      'station_id': _station,
      'member_id': ?_member,
      'customer_name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'start_at': _start.toUtc().toIso8601String(),
      'duration_minutes': _minutes,
      'package_id': ?_pkg,
      'note': _note.trim(),
    };
    try {
      if (_b == null) {
        await api.post('/bookings', body);
      } else {
        await api.put('/bookings/${_b.id}', body);
      }
      Toast.success(_b == null ? 'Booking dibuat' : 'Booking diperbarui');
      if (!mounted) return;
      ref.read(refreshSignal('bookings').notifier).bump();
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _notice.currentContext;
        if (c != null) {
          Scrollable.ensureVisible(
            c,
            alignment: .3,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
    }
  }

  /// Peringatan di bawah ringkasan waktu: satu yang paling penting saja.
  Widget? _warning(
    Station? st,
    RentalPackage? closed,
    List<Booking> dayBookings,
    DateTime now,
  ) {
    const alert = Icons.warning_amber_rounded;
    if (_error != null) {
      return NoticeBox(_error!, tone: Tone.danger, icon: alert);
    }
    final clash = _station == null
        ? null
        : findOverlap(
            dayBookings,
            _station!,
            _start,
            _minutes,
            excludeId: _b?.id,
          );
    if (clash != null) {
      return NoticeBox(
        'Bentrok dengan booking ${clash.customerName} ${Fmt.time(clash.startAt)}–${Fmt.time(clash.endAt)} di ${clash.stationName}. Geser jam atau pilih stasiun lain.',
        tone: Tone.danger,
        icon: alert,
      );
    }
    if (closed != null) {
      return NoticeBox(
        '${closed.name} hanya untuk mulai main ${closed.window}. Geser jam atau pilih durasi lain.',
        tone: Tone.danger,
        icon: alert,
      );
    }
    if (_start.add(Duration(minutes: _minutes)).isBefore(now)) {
      return const NoticeBox(
        'Waktu booking sudah lewat.',
        tone: Tone.warning,
        icon: alert,
      );
    }
    final s = st?.session;
    if (s == null) return null;
    final until = sessionEnd(s, now);
    if (!_start.isBefore(until)) return null;
    return NoticeBox(
      '${st!.name} sedang dipakai ${s.customerName.isEmpty ? 'pelanggan' : s.customerName}'
      '${s.isPackage ? ' sampai sekitar ${Fmt.time(until)}' : ' (argo, tanpa batas waktu)'}. Check-in baru bisa setelah sesinya selesai.',
      tone: Tone.warning,
      icon: Icons.info_outline_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = _b;
    final stations = ref.watch(bookableStationsProvider);
    final st = stations.where((s) => s.id == _station).firstOrNull;
    // Paket bergantung jenis konsol: baru tampil setelah stasiun dipilih.
    final packages = st == null
        ? const <RentalPackage>[]
        : packagesFor(
            ref.watch(packagesProvider).value ?? const [],
            st.consoleType,
          ).where((p) => p.id == _pkg || p.isOpenAt(_start)).toList();
    final picked = packages.where((p) => p.id == _pkg).firstOrNull;
    final closed = picked != null && !picked.isOpenAt(_start) ? picked : null;
    final dayBookings =
        ref.watch(bookingsProvider(Fmt.isoDate(_start))).value ?? const [];
    final end = _start.add(Duration(minutes: _minutes));
    return AppSheet(
      title: b == null ? 'Booking baru' : 'Ubah booking',
      subtitle: b == null
          ? 'Slot dikunci sampai jam mulai + masa tunggu.'
          : '${b.customerName} · dibuat oleh ${b.createdBy}',
      icon: Icons.edit_calendar_outlined,
      actions: [
        AppButton(
          'Simpan booking',
          icon: Icons.event_available_outlined,
          loading: _saving,
          onPressed: _station == null ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Field(
            label: 'Stasiun',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in stations)
                  ChoiceTag(
                    '${s.name} · ${s.consoleType}',
                    selected: s.id == _station,
                    onTap: () => _edit(() {
                      _station = s.id;
                      _pkg = null;
                    }),
                  ),
              ],
            ),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                flex: 3,
                child: Field(
                  label: 'Tanggal',
                  child: AppButton(
                    Fmt.date(_start),
                    icon: Icons.calendar_month_outlined,
                    kind: ButtonKind.outline,
                    expand: true,
                    onPressed: _pickDate,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Field(
                  label: 'Jam mulai',
                  child: AppButton(
                    Fmt.time(_start),
                    icon: Icons.schedule_rounded,
                    kind: ButtonKind.outline,
                    expand: true,
                    onPressed: _pickTime,
                  ),
                ),
              ),
            ],
          ),
          Field(
            label: 'Durasi',
            hint: st == null
                ? 'Pilih stasiun untuk melihat paket.'
                : 'Pilih paket supaya harga terkunci saat check-in, atau durasi saja.',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in durationChoices)
                  ChoiceTag(
                    Fmt.minutes(m),
                    selected: _pkg == null && _minutes == m,
                    onTap: () => _edit(() {
                      _pkg = null;
                      _minutes = m;
                    }),
                  ),
                for (final p in packages)
                  ChoiceTag(
                    '${p.name} · ${Fmt.rupiahCompact(p.price)}',
                    icon: Icons.inventory_2_outlined,
                    selected: _pkg == p.id,
                    onTap: () => _edit(() {
                      _pkg = p.id;
                      _minutes = p.durationMinutes;
                    }),
                  ),
              ],
            ),
          ),
          Column(
            key: _notice,
            spacing: 8,
            children: [
              NoticeBox(
                '${st?.name ?? 'Pilih stasiun'} · ${Fmt.dayShort(_start)} ${Fmt.time(_start)}–${Fmt.time(end)} (${Fmt.minutes(_minutes)})',
                tone: Tone.primary,
                icon: Icons.schedule_rounded,
              ),
              Live(
                every: const Duration(seconds: 30),
                builder: (_, now) =>
                    _warning(st, closed, dayBookings, now) ??
                    const SizedBox.shrink(),
              ),
            ],
          ),
          Field(
            label: 'Member (opsional)',
            hint: 'Booking atas nama member bisa dibayar pakai saldo.',
            child: _pickMember
                ? MemberPicker(
                    value: _member,
                    onChanged: (m) => _edit(() {
                      _member = m?.id;
                      if (m == null) return;
                      _name.text = m.name;
                      if (m.phone.isNotEmpty) _phone.text = m.phone;
                    }),
                  )
                : AppButton(
                    'Pilih member…',
                    icon: Icons.person_search_outlined,
                    kind: ButtonKind.outline,
                    expand: true,
                    onPressed: () => setState(() => _pickMember = true),
                  ),
          ),
          Field(
            label: 'Nama pemesan',
            child: AppInput(
              controller: _name,
              hint: 'Nama pelanggan',
              capitalization: TextCapitalization.words,
              onChanged: (_) => _edit(() {}),
            ),
          ),
          Field(
            label: 'No. HP',
            child: AppInput(
              controller: _phone,
              hint: '08…',
              keyboard: TextInputType.phone,
              onChanged: (_) => _edit(() {}),
            ),
          ),
          Field(
            label: 'Catatan',
            child: AppInput(
              initial: _note,
              hint: 'mis. ulang tahun, 4 stik',
              capitalization: TextCapitalization.sentences,
              onChanged: (v) => _note = v,
            ),
          ),
        ],
      ),
    );
  }
}
