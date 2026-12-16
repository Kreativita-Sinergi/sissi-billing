import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/print/printer.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/shift/shift_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Buka laci kas dengan modal awal.
Future<void> showOpenShift(BuildContext context) =>
    showSheet<void>(context, (_) => const _OpenShift());

/// Tutup [shift] dengan menghitung uang di laci, lalu cetak struknya.
Future<void> showCloseShift(BuildContext context, Shift shift) =>
    showSheet<void>(context, (_) => _CloseShift(shift));

/// Rincian shift yang sudah ditutup + cetak ulang.
Future<void> showShiftDetail(BuildContext context, Shift shift) =>
    showSheet<void>(context, (_) => _ShiftDetail(shift));

class _OpenShift extends ConsumerStatefulWidget {
  const _OpenShift();

  @override
  ConsumerState<_OpenShift> createState() => _OpenShiftState();
}

class _OpenShiftState extends ConsumerState<_OpenShift> {
  int _cash = 0;
  String _note = '';
  bool _loading = false;

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await ref.read(apiProvider).post('/shifts/open', {
        'opening_cash': _cash,
        'note': _note,
      });
      Toast.success('Shift dibuka', 'Semua pembayaran tercatat di shift ini.');
      if (!mounted) return;
      refreshShifts(ref);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal membuka shift', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Buka shift',
    subtitle: 'Hitung uang di laci kas sebelum mulai melayani.',
    icon: Icons.account_balance_wallet_outlined,
    actions: [
      AppButton(
        'Batal',
        kind: ButtonKind.outline,
        onPressed: () => Navigator.pop(context),
      ),
      AppButton('Buka shift', loading: _loading, onPressed: _save),
    ],
    child: Column(
      spacing: 14,
      children: [
        Field(
          label: 'Modal awal di laci',
          hint: 'Uang kembalian yang ada di laci saat ini',
          child: MoneyInput(
            value: _cash,
            autofocus: true,
            onChanged: (v) => setState(() => _cash = v),
          ),
        ),
        _NoteField((v) => _note = v),
      ],
    ),
  );
}

class _CloseShift extends ConsumerStatefulWidget {
  const _CloseShift(this.shift);
  final Shift shift;

  @override
  ConsumerState<_CloseShift> createState() => _CloseShiftState();
}

class _CloseShiftState extends ConsumerState<_CloseShift> {
  int _cash = 0;
  String _note = '';
  bool _loading = false;

  Future<void> _save() async {
    setState(() => _loading = true);
    final printer = ref.read(printerProvider.notifier);
    try {
      final data = await ref.read(apiProvider).post('/shifts/close', {
        'closing_cash': _cash,
        'note': _note,
      });
      final closed = Shift.fromJson((data as Map).cast());
      final diff = closed.difference ?? 0;
      Toast.success(
        'Shift ditutup',
        diff == 0 ? 'Kas cocok.' : 'Selisih kas ${Fmt.rupiah(diff)}',
      );
      if (!mounted) return;
      final settings = ref.read(settingsProvider).value;
      refreshShifts(ref);
      Navigator.pop(context);
      await printer.printShift(closed, settings);
    } on ApiException catch (e) {
      Toast.error('Gagal menutup shift', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(settingsProvider); // dipakai saat mencetak
    final s = widget.shift;
    final diff = _cash - s.expectedCash;
    return AppSheet(
      title: 'Tutup shift',
      subtitle:
          'Dibuka ${Fmt.dateTime(s.openedAt)} oleh ${s.userName} · ${s.transactions} transaksi',
      icon: Icons.lock_outline_rounded,
      actions: [
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          'Tutup & cetak',
          icon: Icons.print_outlined,
          loading: _loading,
          onPressed: _save,
        ),
      ],
      child: Column(
        spacing: 14,
        children: [
          ShiftSummary(s),
          Field(
            label: 'Uang di laci sekarang',
            hint: 'Hitung semua uang tunai di laci, termasuk modal awal',
            child: MoneyInput(
              value: _cash,
              onChanged: (v) => setState(() => _cash = v),
            ),
          ),
          if (_cash > 0)
            NoticeBox(
              diff == 0
                  ? 'Kas cocok 👍'
                  : 'Selisih ${signedRupiah(diff)} ${diff > 0 ? '(lebih)' : '(kurang)'}',
              tone: diffTone(diff),
            ),
          _NoteField((v) => _note = v),
        ],
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField(this.onChanged);
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Field(
    label: 'Catatan (opsional)',
    child: AppInput(
      maxLines: 2,
      capitalization: TextCapitalization.sentences,
      onChanged: onChanged,
    ),
  );
}

class _ShiftDetail extends ConsumerWidget {
  const _ShiftDetail(this.shift);
  final Shift shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final s = shift;
    final diff = s.difference;
    return AppSheet(
      title: 'Shift ${s.userName}',
      subtitle: [
        '${Fmt.dateTime(s.openedAt)} – ${s.closedAt == null ? '…' : Fmt.dateTime(s.closedAt!)}',
        if (s.closedBy.isNotEmpty && s.closedBy != s.userName)
          'ditutup ${s.closedBy}',
      ].join(' · '),
      icon: Icons.account_balance_wallet_outlined,
      actions: [
        AppButton(
          'Cetak',
          icon: Icons.print_outlined,
          kind: ButtonKind.dark,
          onPressed: () =>
              ref.read(printerProvider.notifier).printShift(s, settings),
        ),
      ],
      child: Column(
        spacing: 12,
        children: [
          ShiftSummary(s),
          if (diff != null)
            AppCard(
              color: diffTone(diff).bg,
              borderColor: diffTone(diff).bg,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: InfoRow(
                diff == 0
                    ? 'Kas cocok'
                    : diff > 0
                    ? 'Kas lebih'
                    : 'Kas kurang',
                signedRupiah(diff),
                bold: true,
                color: diffTone(diff).fg,
              ),
            ),
          if (s.note.isNotEmpty)
            NoticeBox('Catatan: ${s.note}', tone: Tone.neutral),
        ],
      ),
    );
  }
}
