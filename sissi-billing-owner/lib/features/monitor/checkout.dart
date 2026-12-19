import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

BillLine _orderLine(SessionOrder o) => (
  label: '${o.qty}× ${o.productName}${o.isCombo ? ' (Kombo)' : ''}',
  amount: o.subtotal,
  caption: o.isCombo ? 'Termasuk Paket Kombo' : '@ ${Fmt.rupiah(o.price)}',
);

/// Rincian tagihan sesi; [d] = rincian terbaru, [live] = potret di monitor.
List<BillLine> checkoutLines(PlaySession live, PlaySession d) {
  if (d.prepaid) return dueLines(d);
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
    for (final o in d.orders) _orderLine(o),
  ];
}

/// Kekurangan sesi bayar di muka: sisa sewa + pesanan yang belum dibayar.
List<BillLine> dueLines(PlaySession d) {
  final rentalDue = d.rentalAmount - d.rentalPaid;
  return [
    if (rentalDue > 0)
      (
        label: 'Sewa · tambahan waktu',
        amount: rentalDue,
        caption: 'Total paket ${Fmt.minutes(d.bookedMinutes)}',
      ),
    for (final o in d.orders)
      if (!o.paid) _orderLine(o),
  ];
}

/// Rincian paket yang dibayar sebelum main (paket + isi kombo Rp0).
List<BillLine> packageLines(RentalPackage p) => [
  (
    label: 'Sewa · ${p.name}',
    amount: p.price,
    caption: Fmt.minutes(p.durationMinutes),
  ),
  for (final it in p.items)
    (
      label: '${it.qty}× ${it.productName} (Kombo)',
      amount: 0,
      caption: 'Termasuk Paket Kombo',
    ),
];

/// Bayar sesi di stasiun ini. Sesi biasa dihentikan otomatis oleh server saat
/// pembayaran diterima; sesi bayar di muka yang masih main hanya membayar
/// kekurangannya dan tetap berjalan. True bila lunas.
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
  final ended = detail.status == 'ended';
  final played = ended ? detail.playedSeconds : session.livePlayed();
  final keepPlaying = detail.prepaid && !ended;
  final trx = await showPayment(
    context,
    title: keepPlaying
        ? 'Bayar kekurangan ${station.name}'
        : 'Bayar ${station.name}',
    subtitle: [
      session.number,
      if (session.customerName.isNotEmpty) session.customerName,
      'main ${Fmt.duration(played)}',
    ].join(' · '),
    lines: checkoutLines(session, detail),
    memberId: session.memberId,
    footnote: detail.prepaid && detail.paidAmount > 0
        ? 'Sudah dibayar di muka ${Fmt.rupiah(detail.paidAmount)}'
              '${keepPlaying ? ' · sesi tetap berjalan' : ''}'
        : null,
    onPay: (i) =>
        keepPlaying ? actions.payDue(station, i) : actions.checkout(session, i),
  );
  if (trx == null) return false;
  Toast.success(
    '${station.name} lunas ${Fmt.rupiah(trx.total)}',
    keepPlaying
        ? 'Sesi tetap berjalan dan selesai sendiri saat waktunya habis.'
        : 'Stasiun kembali kosong dan siap dipakai.',
  );
  return !keepPlaying;
}

/// Bayar dulu, baru main: pembayaran diterima dan sesi dimulai dalam satu
/// langkah. True bila sesi sudah mulai.
Future<bool> showStartPayment(
  BuildContext context,
  WidgetRef ref,
  Station station, {
  required List<BillLine> lines,
  String? packageId,
  int? minutes,
  String customer = '',
  String note = '',
  String? memberId,
}) async {
  final actions = ref.read(monitorActionsProvider.notifier);
  final trx = await showPayment(
    context,
    title: 'Bayar dulu · ${station.name}',
    subtitle:
        'Sesi mulai setelah pembayaran diterima dan selesai sendiri saat waktunya habis',
    lines: lines,
    memberId: memberId,
    payLabel: 'Terima & Mulai',
    onPay: (i) => actions.startPaid(
      station,
      i,
      packageId: packageId,
      minutes: minutes,
      customer: customer,
      note: note,
      memberId: memberId,
    ),
  );
  if (trx == null) return false;
  Toast.success(
    '${station.name} mulai main',
    'Lunas ${Fmt.rupiah(trx.total)} · layar TV sudah terbuka.',
  );
  return true;
}

/// Tambah waktu yang langsung dibayar (bersama kekurangan lain). True bila
/// waktu sudah ditambah.
Future<bool> showExtendPayment(
  BuildContext context,
  WidgetRef ref,
  Station station, {
  required BillLine extra,
  String? packageId,
  int? minutes,
}) async {
  final session = station.session;
  if (session == null) return false;
  final actions = ref.read(monitorActionsProvider.notifier);
  final trx = await showPayment(
    context,
    title: 'Bayar tambah waktu · ${station.name}',
    subtitle: 'Waktu ditambah setelah pembayaran diterima',
    lines: [...dueLines(session), extra],
    memberId: session.memberId,
    payLabel: 'Terima & Tambah',
    onPay: (i) => actions.extendPaid(
      station,
      i,
      packageId: packageId,
      minutes: minutes,
    ),
  );
  if (trx == null) return false;
  Toast.success(
    'Waktu ${station.name} ditambah',
    'Lunas ${Fmt.rupiah(trx.total)}.',
  );
  return true;
}
