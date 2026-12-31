import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/features/members/kpi_highlight.dart';
import 'package:sissi_billing_owner/features/members/member_balance_sheets.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

// Saldo waktu main member: dibeli di sini (masuk transaksi & laporan), dipakai
// dari Monitor → Mulai sesi → "Saldo member".

Future<void> showBuyTime(BuildContext context, MemberDetail m) =>
    showSheet<void>(context, (_) => _BuyTime(m));

/// Koreksi saldo waktu (pemilik).
Future<void> showAdjustTime(BuildContext context, MemberDetail m) =>
    showSheet<void>(context, (_) => _AdjustTime(m));

class _BuyTime extends ConsumerStatefulWidget {
  const _BuyTime(this.m);
  final MemberDetail m;

  @override
  ConsumerState<_BuyTime> createState() => _BuyTimeState();
}

class _BuyTimeState extends ConsumerState<_BuyTime> {
  RentalPackage? _pkg;
  bool _custom = false;
  int _minutes = 60;
  int _price = 0;
  String _method = 'cash';
  int _paid = 0;
  bool _loading = false;

  int get _add => _custom ? _minutes : _pkg?.durationMinutes ?? 0;
  int get _total => _custom ? _price : _pkg?.price ?? 0;

  Future<void> _save() async {
    if (_method == 'cash' && _paid > 0 && _paid < _total) {
      Toast.error('Uang kurang', 'Total ${Fmt.rupiah(_total)}');
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post(
        '/members/${widget.m.id}/time',
        {
          if (_custom) ...{
            'minutes': _minutes,
            'price': _price,
          } else
            'package_id': _pkg!.id,
          'payment_method': _method,
          'paid': _method == 'cash' && _paid > 0 ? _paid : _total,
        },
      );
      final trx = Transaction.fromJson((data as Map).cast());
      Toast.success(
        'Saldo waktu ${widget.m.name} jadi ${Fmt.minutes(trx.memberTimeMinutes ?? 0)}',
        '${trx.number} · ${Fmt.rupiah(trx.total)}',
      );
      if (!mounted) return;
      refreshMembers(ref);
      for (final k in const ['transactions', 'shifts', 'dashboard']) {
        ref.read(refreshSignal(k).notifier).bump();
      }
      ref.invalidate(currentShiftProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    // Paket kombo berisi F&B: tidak bisa disimpan sebagai saldo waktu.
    final packages = (ref.watch(packagesProvider).value ?? const [])
        .where((p) => p.isActive && p.items.isEmpty && !p.hasWindow)
        .toList();
    final short = _method == 'balance' && m.balance < _total;
    final cards = <Widget>[
      for (final p in packages)
        _Choice(
          title: p.name,
          subtitle: [
            Fmt.minutes(p.durationMinutes),
            if (p.consoleType.isNotEmpty) p.consoleType,
          ].join(' · '),
          price: Fmt.rupiah(p.price),
          selected: !_custom && _pkg?.id == p.id,
          onTap: () => setState(() {
            _custom = false;
            _pkg = p;
          }),
        ),
      _Choice(
        title: 'Isi sendiri',
        subtitle: 'Menit & harga bebas',
        selected: _custom,
        onTap: () => setState(() => _custom = true),
      ),
    ];
    return AppSheet(
      title: 'Beli saldo waktu',
      subtitle: '${m.name} · sisa ${Fmt.minutes(m.timeMinutes)}',
      icon: Icons.hourglass_bottom_rounded,
      actions: [
        AppButton(
          _add <= 0
              ? 'Pilih paket'
              : 'Beli ${Fmt.minutes(_add)} · ${Fmt.rupiah(_total)}',
          loading: _loading,
          onPressed: _add <= 0 || short ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Column(
            spacing: 10,
            children: [
              for (var i = 0; i < cards.length; i += 2)
                EqualRow(
                  children: [
                    cards[i],
                    if (i + 1 < cards.length)
                      cards[i + 1]
                    else
                      const SizedBox(),
                  ],
                ),
            ],
          ),
          if (_custom)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: Field(
                    label: 'Durasi (menit)',
                    child: AppInput(
                      initial: '$_minutes',
                      digitsOnly: true,
                      maxLength: 5,
                      onChanged: (v) =>
                          setState(() => _minutes = int.tryParse(v) ?? 0),
                    ),
                  ),
                ),
                Expanded(
                  child: Field(
                    label: 'Harga',
                    child: MoneyInput(
                      value: _price,
                      onChanged: (v) => setState(() => _price = v),
                    ),
                  ),
                ),
              ],
            ),
          Field(
            label: 'Dibayar dengan',
            child: Segmented(
              value: _method,
              options: const {
                'cash': 'Tunai',
                'qris': 'QRIS',
                'transfer': 'Transfer',
                'debit': 'Debit',
                'balance': 'Saldo',
              },
              icons: payIcons,
              onChanged: (v) => setState(() => _method = v),
            ),
          ),
          if (_method == 'balance')
            Text(
              'Saldo ${m.name} ${Fmt.rupiah(m.balance)}${short ? ', tidak cukup' : ''}',
              style: AppText.sub.copyWith(
                color: short ? AppColors.danger : AppColors.sub,
              ),
            ),
          if (_method == 'cash') const NoShiftWarning(),
          if (_method == 'cash' && _total > 0)
            Field(
              label: 'Uang diterima',
              hint: _paid > _total
                  ? 'Kembalian ${Fmt.rupiah(_paid - _total)}'
                  : 'Kosongkan bila uang pas',
              child: MoneyInput(
                value: _paid,
                hint: Fmt.number(_total),
                onChanged: (v) => setState(() => _paid = v),
              ),
            ),
          ResultBox(
            'Saldo waktu setelah beli',
            Fmt.minutes(m.timeMinutes + _add),
            tone: Tone.primary,
          ),
          const Text(
            'Dipakai dari Monitor → Mulai sesi → Saldo member. Sisa waktu yang tidak terpakai kembali ke member.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.price,
  });
  final String title;
  final String subtitle;
  final String? price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.peach : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.lineStrong,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.bold),
            Text(
              subtitle,
              style: AppText.caption.copyWith(color: AppColors.sub),
            ),
            if (price != null)
              Text(
                price!,
                style: AppText.money.copyWith(color: AppColors.primaryDark),
              ),
          ],
        ),
      ),
    ),
  );
}

class _AdjustTime extends ConsumerStatefulWidget {
  const _AdjustTime(this.m);
  final MemberDetail m;

  @override
  ConsumerState<_AdjustTime> createState() => _AdjustTimeState();
}

class _AdjustTimeState extends ConsumerState<_AdjustTime> {
  final _c = TextEditingController();
  bool _add = true;
  String _note = '';
  bool _loading = false;

  int get _minutes => int.tryParse(_c.text) ?? 0;
  int get _delta => _add ? _minutes : -_minutes;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_minutes == 0 || _note.trim().isEmpty) {
      Toast.error('Lengkapi data', 'Isi menit dan alasan koreksi.');
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post(
        '/members/${widget.m.id}/time/adjust',
        {
          'minutes': _delta,
          'note': _note.trim(),
        },
      );
      final d = Member.fromJson((data as Map).cast());
      Toast.success(
        'Saldo waktu dikoreksi',
        '${widget.m.name} sekarang ${Fmt.minutes(d.timeMinutes)}.',
      );
      if (!mounted) return;
      refreshMembers(ref);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.m.timeMinutes;
    final after = current + _delta;
    return AppSheet(
      title: 'Koreksi saldo waktu',
      subtitle: '${widget.m.name} · ${Fmt.minutes(current)}',
      icon: Icons.tune_rounded,
      actions: [
        AppButton(
          'Simpan',
          loading: _loading,
          onPressed: after < 0 ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Segmented(
            value: _add,
            options: const {true: 'Tambah', false: 'Kurangi'},
            onChanged: (v) => setState(() => _add = v),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in const [15, 30, 60, 120])
                ChoiceTag(
                  Fmt.minutes(v),
                  selected: _minutes == v,
                  onTap: () => setState(() => _c.text = '$v'),
                ),
            ],
          ),
          Field(
            label: 'Menit',
            child: AppInput(
              controller: _c,
              digitsOnly: true,
              maxLength: 6,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Field(
            label: 'Alasan',
            child: AppInput(
              hint: 'mis. kompensasi PC error',
              capitalization: TextCapitalization.sentences,
              onChanged: (v) => _note = v,
            ),
          ),
          if (_minutes > 0)
            NoticeBox(
              after < 0
                  ? 'Paling banyak dikurangi ${Fmt.minutes(current)}.'
                  : 'Saldo waktu jadi ${Fmt.minutes(after)}.',
              tone: after < 0 ? Tone.danger : Tone.info,
            ),
        ],
      ),
    );
  }
}
