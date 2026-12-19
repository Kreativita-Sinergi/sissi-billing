import type { BillLine } from '@/components/PaymentDialog'
import { isPackage } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import type { RentalPackage, Session } from '@/types/api'

// Rincian tagihan untuk dialog bayar sesi (checkout, bayar di muka).

export function fullLines(session: Session, d: Session, rental: number, played: number): BillLine[] {
  return [
    {
      label: isPackage(session) ? `Sewa · ${session.package_name}` : 'Sewa · argo',
      amount: rental,
      caption: isPackage(session) ? `${Fmt.minutes(session.booked_minutes)} terpesan` : `${Fmt.duration(played)} × ${Fmt.rupiah(session.price_per_hour)}/jam`,
    },
    ...(d.orders ?? []).map(orderLine),
  ]
}

/** Rincian kekurangan sesi bayar di muka: sisa sewa + pesanan yang belum dibayar. */
export function dueLines(d: Session): BillLine[] {
  const rentalDue = Math.max(0, d.rental_amount - (d.rental_paid ?? 0))
  const lines: BillLine[] = []
  if (rentalDue > 0) lines.push({ label: 'Sewa · tambahan waktu', amount: rentalDue, caption: `Total paket ${Fmt.minutes(d.booked_minutes)}` })
  for (const o of d.orders ?? []) if (!o.paid) lines.push(orderLine(o))
  return lines
}

const orderLine = (o: NonNullable<Session['orders']>[number]): BillLine => ({
  label: `${o.qty}× ${o.product_name}${o.is_combo ? ' (Kombo)' : ''}`,
  amount: o.subtotal,
  caption: o.is_combo ? 'Termasuk Paket Kombo' : `@ ${Fmt.rupiah(o.price)}`,
})

/** Rincian paket yang dibayar sebelum main (paket + isi kombo). */
export function packageLines(p: RentalPackage): BillLine[] {
  return [
    { label: `Sewa · ${p.name}`, amount: p.price, caption: Fmt.minutes(p.duration_minutes) },
    ...(p.items ?? []).map((it) => ({ label: `${it.qty}× ${it.product_name} (Kombo)`, amount: 0, caption: 'Termasuk Paket Kombo' })),
  ]
}

