import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

Future<void> showTopup(BuildContext context, MemberDetail m) =>
    showSheet<void>(context, (_) => _Topup(m));

/// Koreksi saldo (pemilik).
Future<void> showAdjustBalance(BuildContext context, MemberDetail m) =>
    showSheet<void>(context, (_) => _AdjustBalance(m));

Future<void> showRedeemPoints(BuildContext context, MemberDetail m) =>
    showSheet<void>(context, (_) => _RedeemPoints(m));

const payIcons = {
  'cash': Icons.payments_outlined,
  'qris': Icons.qr_code_rounded,
  'transfer': Icons.account_balance_outlined,
  'debit': Icons.credit_card_rounded,
  'balance': Icons.account_balance_wallet_outlined,
};

/// Pengingat: uang tunai tanpa shift terbuka tidak masuk hitungan laci.
class NoShiftWarning extends ConsumerWidget {
  const NoShiftWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(currentShiftProvider);
    if (!shift.hasValue || shift.value != null) return const SizedBox.shrink();
    return const NoticeBox(
      'Belum ada shift terbuka. Uang tunai ini tidak masuk hitungan laci kas.',
      tone: Tone.warning,
      icon: Icons.warning_amber_rounded,
    );
  }
}

/// Hasil akhir: label kiri, angka besar di kanan.
class ResultBox extends StatelessWidget {
  const ResultBox(this.label, this.value, {required this.tone, super.key});
  final String label;
  final String value;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: tone.bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppText.bold)),
        const SizedBox(width: 10),
        Text(
          value,
          style: AppText.moneyBig.copyWith(fontSize: 19, color: tone.fg),
        ),
      ],
    ),
  );
}

class _Topup extends ConsumerStatefulWidget {
  const _Topup(this.m);
  final MemberDetail m;

  @override
  ConsumerState<_Topup> createState() => _TopupState();
}

class _TopupState extends ConsumerState<_Topup> {
  int _amount = 0;
  int _bonus = 0;
  String _method = 'cash';
  bool _loading = false;

  Future<void> _save() async {
    if (_amount < 1000) {
      Toast.error('Isi nominal', 'Minimal isi ulang Rp1.000');
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post(
        '/members/${widget.m.id}/topup',
        {
          'amount': _amount,
          'bonus': _bonus,
          'payment_method': _method,
          'note': '',
        },
      );
      final d = MemberDetail.fromJson((data as Map).cast());
      Toast.success(
        'Saldo ${d.name} jadi ${Fmt.rupiah(d.balance)}',
        'Terima ${Fmt.rupiah(_amount)} ${Fmt.paymentMethod(_method)}.',
      );
      if (!mounted) return;
      refreshMembers(ref);
      ref.read(refreshSignal('shifts').notifier).bump();
      ref.invalidate(currentShiftProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal isi ulang', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return AppSheet(
      title: 'Isi ulang saldo',
      subtitle: '${m.name} · saldo sekarang ${Fmt.rupiah(m.balance)}',
      icon: Icons.account_balance_wallet_outlined,
      tone: Tone.success,
      actions: [
        AppButton(
          _amount == 0 ? 'Isi ulang' : 'Terima ${Fmt.rupiah(_amount)}',
          kind: ButtonKind.success,
          loading: _loading,
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Field(
            label: 'Uang yang dibayar',
            child: MoneyInput(
              value: _amount,
              onChanged: (v) => setState(() => _amount = v),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (v, b) in topupPresets)
                ChoiceTag(
                  b == 0
                      ? Fmt.rupiah(v)
                      : '${Fmt.rupiahCompact(v)} + bonus ${Fmt.rupiahCompact(b)}',
                  selected: _amount == v && _bonus == b,
                  onTap: () => setState(() {
                    _amount = v;
                    _bonus = b;
                  }),
                ),
            ],
          ),
          Field(
            label: 'Bonus saldo (opsional)',
            hint: 'Promo isi ulang, ditambahkan ke saldo tanpa dibayar',
            child: MoneyInput(
              value: _bonus,
              onChanged: (v) => setState(() => _bonus = v),
            ),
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
              },
              icons: payIcons,
              onChanged: (v) => setState(() => _method = v),
            ),
          ),
          if (_method == 'cash') const NoShiftWarning(),
          ResultBox(
            'Saldo setelah isi ulang',
            Fmt.rupiah(m.balance + _amount + _bonus),
            tone: Tone.success,
          ),
        ],
      ),
    );
  }
}

class _AdjustBalance extends ConsumerStatefulWidget {
  const _AdjustBalance(this.m);
  final MemberDetail m;

  @override
  ConsumerState<_AdjustBalance> createState() => _AdjustBalanceState();
}

class _AdjustBalanceState extends ConsumerState<_AdjustBalance> {
  bool _add = true;
  int _amount = 0;
  String _note = '';
  bool _loading = false;

  int get _delta => _add ? _amount : -_amount;

  Future<void> _save() async {
    if (_amount == 0 || _note.trim().isEmpty) {
      Toast.error('Lengkapi data', 'Isi nominal dan alasan koreksi.');
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post(
        '/members/${widget.m.id}/adjust',
        {
          'amount': _delta,
          'note': _note.trim(),
        },
      );
      final d = MemberDetail.fromJson((data as Map).cast());
      Toast.success(
        'Saldo dikoreksi',
        'Saldo ${d.name} sekarang ${Fmt.rupiah(d.balance)}.',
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
    final m = widget.m;
    final after = m.balance + _delta;
    return AppSheet(
      title: 'Koreksi saldo',
      subtitle: '${m.name} · ${Fmt.rupiah(m.balance)}',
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
          Field(
            label: 'Nominal',
            child: MoneyInput(
              value: _amount,
              onChanged: (v) => setState(() => _amount = v),
            ),
          ),
          Field(
            label: 'Alasan',
            child: AppInput(
              hint: 'mis. salah input isi ulang',
              capitalization: TextCapitalization.sentences,
              onChanged: (v) => _note = v,
            ),
          ),
          if (_amount > 0)
            NoticeBox(
              after < 0
                  ? 'Saldo tidak boleh minus. Paling banyak dikurangi ${Fmt.rupiah(m.balance)}.'
                  : 'Saldo jadi ${Fmt.rupiah(after)} (${_add ? '+' : '-'}${Fmt.rupiah(_amount)})',
              tone: after < 0 ? Tone.danger : Tone.info,
            ),
          const Text(
            'Koreksi tercatat di riwayat saldo atas nama Anda dan tidak masuk hitungan kas shift.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _RedeemPoints extends ConsumerStatefulWidget {
  const _RedeemPoints(this.m);
  final MemberDetail m;

  @override
  ConsumerState<_RedeemPoints> createState() => _RedeemPointsState();
}

class _RedeemPointsState extends ConsumerState<_RedeemPoints> {
  late int _points = widget.m.loyaltyPoints;
  String _mode = 'balance';
  String _note = '';
  bool _loading = false;
  RedeemPointsResult? _voucher;

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post(
        '/members/${widget.m.id}/redeem-points',
        {
          'points': _points,
          'mode': _mode,
          'note': _note.trim(),
        },
      );
      final res = RedeemPointsResult.fromJson((data as Map).cast());
      if (!mounted) return;
      refreshMembers(ref);
      if (_mode == 'voucher') {
        // Kode voucher harus sempat dicatat, jadi tidak cukup lewat toast.
        setState(() => _voucher = res);
        return;
      }
      Toast.success(
        'Ditukar ke saldo ${Fmt.rupiah(res.valueRp)}',
        'Sisa poin ${widget.m.name}: ${Fmt.number(res.pointsAfter)} poin.',
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal menukar poin', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final v = _voucher;
    if (v != null) {
      return AppSheet(
        title: 'Voucher dibuat',
        subtitle:
            'Senilai ${Fmt.rupiah(v.valueRp)} · sisa ${Fmt.number(v.pointsAfter)} poin',
        icon: Icons.card_giftcard_rounded,
        tone: Tone.success,
        actions: [
          AppButton('Selesai', onPressed: () => Navigator.pop(context)),
        ],
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: SelectableText(
              v.voucherCode,
              style: AppText.moneyBig.copyWith(color: AppColors.purple),
            ),
          ),
        ),
      );
    }
    final value = ref.watch(settingsProvider).value?.loyaltyPointValueRp ?? 500;
    final max = m.loyaltyPoints;
    final ok = _points >= 1 && _points <= max;
    return AppSheet(
      title: 'Tukar poin loyalitas',
      subtitle:
          '${m.name} · tersedia ${Fmt.number(max)} poin (1 poin = ${Fmt.rupiah(value)})',
      icon: Icons.card_giftcard_rounded,
      tone: Tone.purple,
      actions: [
        AppButton(
          'Tukar ${Fmt.number(_points)} poin',
          loading: _loading,
          onPressed: ok ? _save : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Segmented(
            value: _mode,
            options: const {
              'balance': 'Tambah ke saldo',
              'voucher': 'Voucher hadiah',
            },
            onChanged: (x) => setState(() => _mode = x),
          ),
          Field(
            label: 'Jumlah poin ditukar',
            hint: 'Maksimal ${Fmt.number(max)} poin',
            error: _points > max ? 'Maksimal ${Fmt.number(max)} poin' : null,
            child: AppInput(
              initial: '$_points',
              digitsOnly: true,
              maxLength: 9,
              onChanged: (x) => setState(() => _points = int.tryParse(x) ?? 0),
            ),
          ),
          Field(
            label: 'Catatan (opsional)',
            child: AppInput(
              hint: 'mis. tukar poin mingguan',
              onChanged: (x) => _note = x,
            ),
          ),
          ResultBox(
            _mode == 'balance' ? 'Masuk saldo deposit' : 'Nilai voucher',
            Fmt.rupiah(_points * value),
            tone: Tone.purple,
          ),
        ],
      ),
    );
  }
}
