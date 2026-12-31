import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/print/printer.dart';
import 'package:sissi_billing_owner/core/sound.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/payment/member_picker.dart';
import 'package:sissi_billing_owner/features/payment/payment_calc.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

typedef BillLine = ({String label, int amount, String? caption});
typedef PayInput = ({
  String method,
  int paid,
  int discount,
  String? memberId,
  int redeemPoints,
});

/// Gambar dari data URL server; null bila kosong/rusak.
Uint8List? dataUrlBytes(String? url) {
  if (url == null || !url.startsWith('data:image/')) return null;
  try {
    return base64Decode(url.substring(url.indexOf(',') + 1));
  } on FormatException {
    return null;
  }
}

/// Pembayaran: rincian, diskon, poin, metode bayar, kembalian, lalu layar
/// sukses dengan cetak struk. [onPay] menjalankan API (checkout sesi / jual
/// F&B) dan mengembalikan transaksinya. Hasilnya null bila dibatalkan.
Future<Transaction?> showPayment(
  BuildContext context, {
  required String title,
  required List<BillLine> lines,
  required Future<Transaction> Function(PayInput input) onPay,
  String? subtitle,
  String? memberId,
  String? footnote,
  String? payLabel,
}) async {
  Transaction? done;
  await showSheet<void>(
    context,
    (_) => _Payment(
      title: title,
      subtitle: subtitle,
      lines: lines,
      memberId: memberId,
      footnote: footnote,
      payLabel: payLabel,
      onPay: (i) async => done = await onPay(i),
    ),
  );
  return done;
}

class _Payment extends ConsumerStatefulWidget {
  const _Payment({
    required this.title,
    required this.lines,
    required this.onPay,
    this.subtitle,
    this.memberId,
    this.footnote,
    this.payLabel,
  });
  final String title;
  final String? subtitle;
  final List<BillLine> lines;
  final String? memberId;

  /// Catatan di bawah rincian (mis. yang sudah dibayar di muka).
  final String? footnote;

  /// Label tombol bayar; default "Terima Rp…".
  final String? payLabel;
  final Future<Transaction> Function(PayInput) onPay;

  @override
  ConsumerState<_Payment> createState() => _PaymentState();
}

class _PaymentState extends ConsumerState<_Payment> {
  late String? _memberId = widget.memberId;
  String? _method;
  int _discount = 0;
  int _points = 0;
  int _paid = 0;
  String? _error;
  bool _loading = false;
  Transaction? _done;

  Future<void> _pay(PaymentCalc calc, String method, Member? member) async {
    final problem = method == 'cash' && _paid < calc.total
        ? 'Uang diterima kurang dari total.'
        : method == 'balance' && member == null
        ? 'Pilih member yang membayar.'
        : method == 'balance' && member!.balance < calc.total
        ? 'Saldo member tidak cukup.'
        : null;
    setState(() {
      _error = problem;
      _loading = problem == null;
    });
    if (problem != null) return;
    try {
      final trx = await widget.onPay((
        method: method,
        paid: method == 'cash' ? _paid : calc.total,
        discount: _discount,
        memberId: _memberId,
        redeemPoints: calc.points,
      ));
      if (!mounted) return;
      ref.read(soundProvider).play(AppSound.success);
      ref.read(refreshSignal('transactions').notifier).bump();
      ref.read(refreshSignal('shifts').notifier).bump();
      ref.read(refreshSignal('dashboard').notifier).bump();
      ref
        ..invalidate(currentShiftProvider)
        ..invalidate(membersProvider)
        ..invalidate(productsProvider);
      setState(() => _done = trx);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    if (_done != null) return _Success(_done!, settings);

    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final member = members.where((m) => m.id == _memberId).firstOrNull;
    // Member sesi yang punya saldo: langsung tawarkan bayar pakai saldo.
    final method =
        _method ??
        (widget.memberId != null && (member?.balance ?? 0) > 0
            ? 'balance'
            : 'cash');
    final loyalty = settings?.loyaltyEnabled ?? false;
    final pointValue = settings?.loyaltyPointValueRp ?? 500;
    final available = loyalty ? member?.loyaltyPoints ?? 0 : 0;
    final calc = PaymentCalc(
      subtotal: widget.lines.fold(0, (s, l) => s + l.amount),
      discount: _discount,
      taxPercent: settings?.taxPercent ?? 0,
      availablePoints: available,
      wantedPoints: _points,
      pointValue: pointValue,
    );
    final qris = method == 'qris' && (settings?.hasQris ?? false)
        ? dataUrlBytes(ref.watch(qrisProvider).value?.image)
        : null;
    final change = _paid - calc.total;

    return PopScope(
      canPop: !_loading,
      child: AppSheet(
        title: widget.title,
        subtitle: widget.subtitle,
        icon: Icons.account_balance_wallet_outlined,
        closable: !_loading,
        actions: [
          AppButton(
            '${widget.payLabel ?? 'Terima'} ${Fmt.rupiah(calc.total)}',
            loading: _loading,
            onPressed: () => _pay(calc, method, member),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final l in widget.lines) ...[
                    InfoRow(l.label, Fmt.rupiah(l.amount)),
                    if (l.caption != null)
                      Text(l.caption!, style: AppText.caption),
                  ],
                  const Divider(height: 18, color: AppColors.lineStrong),
                  if (calc.total != calc.subtotal)
                    InfoRow('Subtotal', Fmt.rupiah(calc.subtotal)),
                  if (_discount > 0)
                    InfoRow(
                      'Diskon',
                      '-${Fmt.rupiah(_discount)}',
                      color: AppColors.success,
                    ),
                  if (calc.pointsDiscount > 0)
                    InfoRow(
                      'Tukar ${calc.points} poin',
                      '-${Fmt.rupiah(calc.pointsDiscount)}',
                      color: AppColors.purple,
                    ),
                  if (calc.tax > 0)
                    InfoRow(
                      'Pajak ${Fmt.number(calc.taxPercent)}%',
                      Fmt.rupiah(calc.tax),
                    ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Total', style: AppText.title),
                      ),
                      Text(
                        Fmt.rupiah(calc.total),
                        style: AppText.moneyBig.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (widget.footnote != null)
              NoticeBox(
                widget.footnote!,
                tone: Tone.success,
                icon: Icons.verified_outlined,
              ),
            Field(
              label: 'Metode bayar',
              child: Segmented(
                value: method,
                options: const {
                  'cash': 'Tunai',
                  'qris': 'QRIS',
                  'transfer': 'Transfer',
                  'debit': 'Debit',
                  'balance': 'Saldo',
                },
                icons: const {
                  'cash': Icons.payments_outlined,
                  'qris': Icons.qr_code_rounded,
                  'transfer': Icons.account_balance_outlined,
                  'debit': Icons.credit_card_rounded,
                  'balance': Icons.account_balance_wallet_outlined,
                },
                onChanged: (v) => setState(() {
                  _method = v;
                  _error = null;
                }),
              ),
            ),
            switch (method) {
              'balance' => Field(
                label: 'Member yang membayar',
                child: MemberPicker(
                  value: _memberId,
                  minBalance: calc.total,
                  onChanged: (m) => setState(() {
                    _method = 'balance';
                    _memberId = m?.id;
                    _points = 0;
                  }),
                ),
              ),
              'cash' => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Field(
                    label: 'Uang diterima',
                    child: MoneyInput(
                      value: _paid,
                      onChanged: (v) => setState(() => _paid = v),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in calc.quickCash)
                        ChoiceTag(
                          a == calc.total ? 'Uang pas' : Fmt.rupiah(a),
                          selected: _paid == a,
                          onTap: () => setState(() => _paid = a),
                        ),
                    ],
                  ),
                  if (_paid > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: change >= 0
                            ? AppColors.successLight
                            : AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InfoRow(
                        change >= 0 ? 'Kembalian' : 'Kurang',
                        Fmt.rupiah(change.abs()),
                        bold: true,
                        valueSize: 20,
                        color: change >= 0
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                    ),
                ],
              ),
              'qris' when qris != null => Center(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        qris,
                        width: 240,
                        height: 240,
                        fit: BoxFit.contain,
                        semanticLabel: 'QRIS',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Minta pelanggan memindai QRIS ini, lalu tekan Terima setelah pembayaran masuk.',
                      style: AppText.sub,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              _ => NoticeBox(
                'Pastikan pembayaran ${Fmt.paymentMethod(method)} sebesar ${Fmt.rupiah(calc.total)} sudah masuk sebelum menekan Terima.'
                '${method == 'qris' ? ' Upload gambar QRIS di Pengaturan supaya QR tampil di sini.' : ''}',
              ),
            },
            Field(
              label: 'Diskon (Rp)',
              child: MoneyInput(
                value: _discount,
                onChanged: (v) => setState(
                  () => _discount = v > calc.subtotal ? calc.subtotal : v,
                ),
              ),
            ),
            if (loyalty && method != 'balance')
              Field(
                label: 'Member (untuk poin loyalitas)',
                child: MemberPicker(
                  value: _memberId,
                  onChanged: (m) => setState(() {
                    _method = method;
                    _memberId = m?.id;
                    _points = 0;
                  }),
                ),
              ),
            if (available > 0 && pointValue > 0)
              SwitchRow(
                title: 'Pakai ${calc.maxPoints} poin ${member?.name ?? ''}',
                subtitle:
                    'Punya ${Fmt.number(available)} poin · 1 poin = potongan ${Fmt.rupiah(pointValue)}',
                value: calc.points > 0,
                onChanged: (on) => setState(() => _points = on ? available : 0),
              ),
            if (_error != null)
              NoticeBox(
                _error!,
                tone: Tone.danger,
                icon: Icons.error_outline_rounded,
              ),
          ],
        ),
      ),
    );
  }
}

class _Success extends ConsumerWidget {
  const _Success(this.trx, this.settings);
  final Transaction trx;
  final Settings? settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppSheet(
    title: 'Pembayaran berhasil',
    subtitle: trx.number,
    icon: Icons.check_circle_outline_rounded,
    tone: Tone.success,
    actions: [
      AppButton(
        'Cetak struk',
        icon: Icons.print_outlined,
        kind: ButtonKind.outline,
        onPressed: () =>
            ref.read(printerProvider.notifier).printReceipt(trx, settings),
      ),
      AppButton('Selesai', onPressed: () => Navigator.pop(context)),
    ],
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InfoRow('Total', Fmt.rupiah(trx.total), bold: true),
          InfoRow(Fmt.paymentMethod(trx.paymentMethod), Fmt.rupiah(trx.paid)),
          if (trx.changeAmount > 0)
            InfoRow(
              'Kembalian',
              Fmt.rupiah(trx.changeAmount),
              bold: true,
              valueSize: 22,
              color: AppColors.success,
            ),
          if (trx.memberBalance != null)
            InfoRow(
              'Sisa saldo ${trx.memberName}',
              Fmt.rupiah(trx.memberBalance!),
              color: AppColors.primary,
            ),
          if (trx.pointsEarned > 0)
            InfoRow(
              'Poin didapat',
              '+${Fmt.number(trx.pointsEarned)} poin',
              color: AppColors.purple,
            ),
          if (trx.memberPoints != null)
            InfoRow(
              'Saldo poin member',
              '${Fmt.number(trx.memberPoints!)} poin',
            ),
        ],
      ),
    ),
  );
}
