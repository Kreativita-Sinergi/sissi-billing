import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Rincian tagihan sesi; [d] = rincian terbaru, [live] = potret di monitor.
List<BillLine> checkoutLines(PlaySession live, PlaySession d) {
  final ended = d.status == 'ended';
  final played = ended ? d.playedSeconds : live.livePlayed();
  return [
    (
      label: live.isPackage ? 'Sewa · ${live.packageName}' : 'Sewa · argo',
      amount: ended ? d.rentalAmount : live.liveRental(),
      caption: live.isPackage
          ? '${Fmt.minutes(live.bookedMinutes)} terpesan'
          : '${Fmt.duration(played)} × ${Fmt.rupiah(live.pricePerHour)}/jam',
    ),
    for (final o in d.orders)
      (
        label: '${o.qty}× ${o.productName}${o.isCombo ? ' (Kombo)' : ''}',
        amount: o.subtotal,
        caption: o.isCombo
            ? 'Termasuk Paket Kombo'
            : '@ ${Fmt.rupiah(o.price)}',
      ),
  ];
}

/// Bayar sesi di stasiun ini. Sesi yang masih berjalan dihentikan otomatis
/// oleh server saat pembayaran diterima. True bila lunas.
Future<bool> showCheckout(
  BuildContext context,
  WidgetRef ref,
  Station station,
) async {
  final session = station.session;
  if (session == null) return false;
  final actions = ref.read(monitorActionsProvider.notifier);
  final detail = await actions.fetchSession(station);
  if (detail == null || !context.mounted) return false;
  final played = detail.status == 'ended'
      ? detail.playedSeconds
      : session.livePlayed();
  final trx = await showPayment(
    context,
    title: 'Bayar ${station.name}',
    subtitle: [
      session.number,
      if (session.customerName.isNotEmpty) session.customerName,
      'main ${Fmt.duration(played)}',
    ].join(' · '),
    lines: checkoutLines(session, detail),
    memberId: session.memberId,
    onPay: (i) => actions.checkout(session, i),
  );
  if (trx == null) return false;
  Toast.success(
    '${station.name} lunas ${Fmt.rupiah(trx.total)}',
    'Stasiun kembali kosong dan siap dipakai.',
  );
  return true;
}
