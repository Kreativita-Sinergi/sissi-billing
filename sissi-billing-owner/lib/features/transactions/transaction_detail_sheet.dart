import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/print/printer.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/transactions/transactions.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Rincian transaksi: item, pembayaran, cetak ulang struk, batalkan (pemilik).
Future<void> showTransactionDetail(BuildContext context, String id) =>
    showSheet<void>(context, (_) => _Detail(id));

class _Detail extends ConsumerStatefulWidget {
  const _Detail(this.id);
  final String id;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  bool _voiding = false;

  Future<void> _void(Transaction t) async {
    final ok = await confirm(
      context,
      title: 'Batalkan transaksi?',
      message:
          'Transaksi ${t.number} senilai ${Fmt.rupiah(t.total)} ditandai batal dan stok F&B dikembalikan. Tidak bisa diurungkan.',
      confirmLabel: 'Batalkan transaksi',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _voiding = true);
    try {
      await ref.read(apiProvider).post('/transactions/${t.id}/void');
      Toast.success('Transaksi dibatalkan', t.number);
      if (!mounted) return;
      for (final k in const ['transactions', 'dashboard', 'shifts']) {
        ref.read(refreshSignal(k).notifier).bump();
      }
      ref.read(refreshSignal('members').notifier).bump();
      ref
        ..invalidate(currentShiftProvider)
        ..invalidate(membersProvider)
        ..invalidate(productsProvider);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
    } finally {
      if (mounted) setState(() => _voiding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = txDetailProvider(widget.id);
    final value = ref.watch(provider);
    final settings = ref.watch(settingsProvider).value;
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final t = value.value;
    final isVoid = t?.status == 'void';
    return PopScope(
      canPop: !_voiding,
      child: AppSheet(
        title: t?.number ?? 'Transaksi',
        subtitle: t == null ? null : Fmt.dateTime(t.createdAt),
        icon: Icons.receipt_long_outlined,
        tone: isVoid ? Tone.danger : Tone.primary,
        closable: !_voiding,
        actions: [
          if (t != null && owner && !isVoid)
            AppButton(
              'Batalkan',
              icon: Icons.block_rounded,
              kind: ButtonKind.dangerSoft,
              loading: _voiding,
              onPressed: () => _void(t),
            ),
          if (t != null)
            AppButton(
              'Cetak struk',
              icon: Icons.print_outlined,
              onPressed: _voiding
                  ? null
                  : () => ref
                        .read(printerProvider.notifier)
                        .printReceipt(t, settings),
            ),
        ],
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(provider),
          builder: _Body.new,
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.t);
  final Transaction t;

  @override
  Widget build(BuildContext context) {
    final isVoid = t.status == 'void';
    final strike = isVoid
        ? const TextStyle(
            color: AppColors.muted,
            decoration: TextDecoration.lineThrough,
          )
        : null;
    const line = Divider(height: 24, color: AppColors.lineStrong);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isVoid) ...[
          NoticeBox(
            'Dibatalkan${t.voidedAt == null ? '' : ' ${Fmt.dateTime(t.voidedAt!)}'}',
            tone: Tone.danger,
          ),
          const SizedBox(height: 10),
        ],
        InfoRow(
          'Stasiun',
          t.stationName.isNotEmpty
              ? t.stationName
              : t.sessionId != null
              ? '-'
              : 'Kasir F&B',
        ),
        if (t.customerName.isNotEmpty) InfoRow('Pelanggan', t.customerName),
        if (t.memberId != null)
          InfoRow('Member', t.memberName.isEmpty ? 'Ya' : t.memberName),
        if (t.playSeconds > 0)
          InfoRow('Lama main', Fmt.duration(t.playSeconds)),
        InfoRow('Kasir', t.cashierName),
        InfoRow('Metode', Fmt.paymentMethod(t.paymentMethod)),
        if (t.note.isNotEmpty) InfoRow('Catatan', t.note),
        line,
        if (t.items.isEmpty)
          const Text('Tidak ada rincian item.', style: AppText.caption),
        for (final it in t.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                IconTile(
                  it.kind == 'rental'
                      ? Icons.sports_esports_outlined
                      : Icons.local_cafe_outlined,
                  tone: it.kind == 'rental' ? Tone.primary : Tone.teal,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        it.qty > 1 ? '${it.qty}× ${it.name}' : it.name,
                        style: AppText.body,
                      ),
                      if (it.qty > 1)
                        Text(
                          '@ ${Fmt.rupiah(it.price)}',
                          style: AppText.caption,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  Fmt.rupiah(it.subtotal),
                  style: AppText.money.merge(strike),
                ),
              ],
            ),
          ),
        line,
        if (t.discount > 0)
          InfoRow(
            'Diskon',
            '-${Fmt.rupiah(t.discount)}',
            color: AppColors.success,
          ),
        if (t.tax > 0) InfoRow('Pajak', Fmt.rupiah(t.tax)),
        Row(
          children: [
            const Expanded(child: Text('Total', style: AppText.title)),
            Text(
              Fmt.rupiah(t.total),
              style: AppText.moneyBig
                  .copyWith(fontSize: 22, color: AppColors.primaryDark)
                  .merge(strike),
            ),
          ],
        ),
        InfoRow('Dibayar', Fmt.rupiah(t.paid)),
        if (t.changeAmount > 0)
          InfoRow('Kembalian', Fmt.rupiah(t.changeAmount)),
      ],
    );
  }
}
