import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '@/api/client'
import { PaymentDialog, type BillLine, type PayInput } from '@/components/PaymentDialog'
import { toast } from '@/components/ui/toast'
import { isPrepaid, livePlayedSeconds, liveRentalAmount } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { useRealtime } from '@/store/realtime'
import type { Session, Station, Transaction } from '@/types/api'
import { sessionActions, sessionKey, type StartInput } from './actions'
import { dueLines, fullLines } from './billLines'

/**
 * Dialog bayar untuk sesi di stasiun ini. Sesi biasa dihentikan otomatis oleh
 * server saat pembayaran diterima. Sesi bayar di muka hanya ditagih
 * kekurangannya; bila masih berjalan, sesi tetap jalan.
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
  const prepaid = isPrepaid(d)
  // Bayar di muka & masih main: bayar kekurangan tanpa stop.
  const keepPlaying = prepaid && !ended
  const lines = prepaid ? dueLines(d) : fullLines(session, d, ended ? d.rental_amount : liveRentalAmount(session), played)
  return (
    <PaymentDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={keepPlaying ? `Bayar kekurangan ${station.name}` : `Bayar ${station.name}`}
      subtitle={[session.number, session.customer_name, `main ${Fmt.duration(played)}`].filter(Boolean).join(' · ')}
      lines={lines}
      memberId={session.member_id}
      footnote={prepaid && (d.paid_amount ?? 0) > 0 ? `Sudah dibayar di muka ${Fmt.rupiah(d.paid_amount ?? 0)}${keepPlaying ? ' · sesi tetap berjalan' : ''}` : undefined}
      onPay={async (i) => {
        if (keepPlaying) return sessionActions.pay(station, i)
        const trx = await sessionActions.checkout(session, i)
        void useRealtime.getState().refresh()
        return trx
      }}
      onDone={(trx) => {
        if (keepPlaying) {
          toast.success(`${station.name} lunas ${Fmt.rupiah(trx.total)}`, 'Sesi tetap berjalan dan selesai sendiri saat waktunya habis.')
          onClose()
          return
        }
        toast.success(`${station.name} lunas ${Fmt.rupiah(trx.total)}`, 'Stasiun kembali kosong dan siap dipakai.')
        onPaid?.()
      }}
    />
  )
}

/**
 * Bayar dulu, baru main: pembayaran diterima dan sesi dimulai dalam satu
 * langkah. Batal = kembali tanpa memulai apa pun.
 */
export function StartPaymentDialog({ station, input, lines, onBack, onDone }: {
  station: Station
  input: StartInput
  lines: BillLine[]
  onBack: () => void
  onDone: () => void
}) {
  return (
    <PaymentDialog
      open
      onOpenChange={(o) => !o && onBack()}
      title={`Bayar dulu · ${station.name}`}
      subtitle="Sesi mulai setelah pembayaran diterima dan selesai sendiri saat waktunya habis"
      lines={lines}
      memberId={input.memberId}
      payLabel="Terima & Mulai"
      onPay={(i: PayInput) => sessionActions.startPaid(station, input, i)}
      onDone={(trx: Transaction) => {
        toast.success(`${station.name} mulai main`, `Lunas ${Fmt.rupiah(trx.total)} · layar TV sudah terbuka.`)
        onDone()
      }}
    />
  )
}

/** Tambah waktu yang langsung dibayar. */
export function ExtendPaymentDialog({ station, input, lines, onBack, onDone }: {
  station: Station
  input: { packageId?: string; minutes?: number }
  lines: BillLine[]
  onBack: () => void
  onDone: () => void
}) {
  return (
    <PaymentDialog
      open
      onOpenChange={(o) => !o && onBack()}
      title={`Bayar tambah waktu · ${station.name}`}
      subtitle="Waktu ditambah setelah pembayaran diterima"
      lines={lines}
      memberId={station.session?.member_id}
      payLabel="Terima & Tambah"
      onPay={(i: PayInput) => sessionActions.extendPaid(station, input, i)}
      onDone={(trx: Transaction) => {
        toast.success(`Waktu ${station.name} ditambah`, `Lunas ${Fmt.rupiah(trx.total)}.`)
        onDone()
      }}
    />
  )
}
