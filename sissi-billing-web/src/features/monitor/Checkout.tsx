import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '@/api/client'
import { PaymentDialog, type BillLine } from '@/components/PaymentDialog'
import { toast } from '@/components/ui/toast'
import { livePlayedSeconds, liveRentalAmount, isPackage } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { useRealtime } from '@/store/realtime'
import type { Session, Station } from '@/types/api'
import { sessionActions, sessionKey } from './actions'

/**
 * Dialog bayar untuk sesi di stasiun ini. Sesi yang masih berjalan dihentikan
 * otomatis oleh server saat pembayaran diterima.
 */
export function CheckoutDialog({ station: live, onClose, onPaid }: { station: Station; onClose: () => void; onPaid?: () => void }) {
  // Potret sesi dibekukan saat dialog dibuka supaya rincian tidak berubah
  // (dan dialog tidak hilang) ketika WebSocket mengabarkan sesi sudah lunas.
  const [station] = useState(live)
  const session = station.session
  const detail = useQuery({ queryKey: sessionKey(session?.id ?? ''), queryFn: () => api.get<Session>(`/sessions/${session?.id}`), enabled: !!session })
  if (!session) return null
  const d = detail.data ?? session
  const ended = d.status === 'ended'
  const played = ended ? d.played_seconds : livePlayedSeconds(session)
  const rental = ended ? d.rental_amount : liveRentalAmount(session)
  const lines: BillLine[] = [
    {
      label: isPackage(session) ? `Sewa · ${session.package_name}` : 'Sewa · argo',
      amount: rental,
      caption: isPackage(session) ? `${Fmt.minutes(session.booked_minutes)} terpesan` : `${Fmt.duration(played)} × ${Fmt.rupiah(session.price_per_hour)}/jam`,
    },
    ...(d.orders ?? []).map((o) => ({
      label: `${o.qty}× ${o.product_name}${o.is_combo ? ' (Kombo)' : ''}`,
      amount: o.subtotal,
      caption: o.is_combo ? 'Termasuk Paket Kombo' : `@ ${Fmt.rupiah(o.price)}`,
    })),
  ]
  return (
    <PaymentDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Bayar ${station.name}`}
      subtitle={[session.number, session.customer_name, `main ${Fmt.duration(played)}`].filter(Boolean).join(' · ')}
      lines={lines}
      memberId={session.member_id}
      onPay={async (i) => {
        const trx = await sessionActions.checkout(session, i)
        void useRealtime.getState().refresh()
        return trx
      }}
      onDone={(trx) => {
        toast.success(`${station.name} lunas ${Fmt.rupiah(trx.total)}`, 'Stasiun kembali kosong dan siap dipakai.')
        onPaid?.()
      }}
    />
  )
}
