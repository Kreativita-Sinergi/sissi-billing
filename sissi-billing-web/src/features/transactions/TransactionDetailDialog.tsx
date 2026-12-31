import { useQuery, useQueryClient } from '@tanstack/react-query'
import { Ban, Coffee, Gamepad2, Printer, Receipt } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useSettings } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { printReceipt } from '@/lib/receipt'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import type { Transaction } from '@/types/api'
import { txDetailKey } from './transactions'

/** Rincian transaksi: item, pembayaran, cetak ulang struk, batalkan (pemilik). */
export function TransactionDetailDialog({ id, onClose }: { id: string | null; onClose: () => void }) {
  return id ? <DetailBody id={id} onClose={onClose} /> : null
}

function DetailBody({ id, onClose }: { id: string; onClose: () => void }) {
  const qc = useQueryClient()
  const owner = useIsOwner()
  const settings = useSettings().data
  const q = useQuery({ queryKey: txDetailKey(id), queryFn: () => api.get<Transaction>(`/transactions/${id}`) })
  const [voiding, setVoiding] = useState(false)
  const t = q.data

  const doVoid = async () => {
    if (!t) return
    const ok = await confirm({
      title: 'Batalkan transaksi?',
      message: `Transaksi ${t.number} senilai ${Fmt.rupiah(t.total)} ditandai batal dan stok F&B dikembalikan. Tidak bisa diurungkan.`,
      confirmLabel: 'Batalkan transaksi',
      danger: true,
    })
    if (!ok) return
    setVoiding(true)
    try {
      await api.post(`/transactions/${t.id}/void`)
      toast.success('Transaksi dibatalkan', t.number)
      void qc.invalidateQueries({ queryKey: qk.transactions })
      void qc.invalidateQueries({ queryKey: qk.products })
      void qc.invalidateQueries({ queryKey: ['shift'] })
      void qc.invalidateQueries({ queryKey: qk.members })
      void qc.invalidateQueries({ queryKey: qk.dashboard })
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setVoiding(false)
    }
  }

  const isVoid = t?.status === 'void'
  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={t?.number ?? 'Transaksi'}
      subtitle={t ? Fmt.dateTime(t.created_at) : undefined}
      icon={<Receipt />}
      tone={isVoid ? 'danger' : 'primary'}
      closable={!voiding}
      actions={
        t ? (
          <>
            {owner && !isVoid ? (
              <Button variant="danger-soft" onClick={doVoid} loading={voiding}>
                <Ban /> Batalkan
              </Button>
            ) : null}
            <Button onClick={() => printReceipt(t, settings)} disabled={voiding}>
              <Printer /> Cetak struk
            </Button>
          </>
        ) : undefined
      }
    >
      {q.isPending ? (
        <LoadingState className="py-12" />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : t ? (
        <div className="pb-2">
          {isVoid ? (
            <p className="mb-3 rounded-xl bg-danger-light px-4 py-3 text-[13.5px] font-bold text-danger">
              Dibatalkan{t.voided_at ? ` ${Fmt.dateTime(t.voided_at)}` : ''}
            </p>
          ) : null}
          <div className="space-y-0.5">
            <KV k="Stasiun" v={t.station_name || (t.session_id ? '-' : 'Kasir F&B')} />
            {t.customer_name ? <KV k="Pelanggan" v={t.customer_name} /> : null}
            {t.member_id ? <KV k="Member" v={t.member_name || 'Ya'} /> : null}
            {t.play_seconds > 0 ? <KV k="Lama main" v={Fmt.duration(t.play_seconds)} /> : null}
            <KV k="Kasir" v={t.cashier_name} />
            <KV k="Metode" v={<Pill tone="neutral">{Fmt.paymentMethod(t.payment_method)}</Pill>} />
            {t.note ? <KV k="Catatan" v={t.note} /> : null}
          </div>
          <div className="my-3 border-t border-dashed border-line-strong" />
          <div className="space-y-2">
            {(t.items ?? []).map((it) => (
              <div key={it.id} className="flex items-center gap-2.5 text-[14px]">
                <div className={cn('grid size-7 shrink-0 place-items-center rounded-lg [&_svg]:size-[15px]', it.kind === 'rental' ? 'bg-peach text-primary' : 'bg-mint text-teal')}>
                  {it.kind === 'rental' ? <Gamepad2 /> : <Coffee />}
                </div>
                <div className="min-w-0 flex-1">
                  <p className="truncate">{it.qty > 1 ? `${it.qty}× ${it.name}` : it.name}</p>
                  {it.qty > 1 ? <p className="tabular text-[12px] text-muted">@ {Fmt.rupiah(it.price)}</p> : null}
                </div>
                <span className={cn('tabular font-bold', isVoid && 'text-muted line-through')}>{Fmt.rupiah(it.subtotal)}</span>
              </div>
            ))}
            {(t.items ?? []).length === 0 ? <p className="text-[13px] text-muted">Tidak ada rincian item.</p> : null}
          </div>
          <div className="my-3 border-t border-dashed border-line-strong" />
          <div className="space-y-0.5">
            {t.discount > 0 ? <KV k="Diskon" v={<span className="text-success">-{Fmt.rupiah(t.discount)}</span>} /> : null}
            {t.tax > 0 ? <KV k="Pajak" v={Fmt.rupiah(t.tax)} /> : null}
            <div className="flex items-baseline justify-between py-1">
              <span className="text-[15px] font-extrabold">Total</span>
              <span className={cn('tabular text-[22px] font-extrabold', isVoid ? 'text-muted line-through' : 'text-primary-dark')}>{Fmt.rupiah(t.total)}</span>
            </div>
            <KV k="Dibayar" v={Fmt.rupiah(t.paid)} />
            {t.change_amount > 0 ? <KV k="Kembalian" v={Fmt.rupiah(t.change_amount)} /> : null}
          </div>
        </div>
      ) : null}
    </Dialog>
  )
}

function KV({ k, v }: { k: string; v: React.ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-4 py-1 text-[14px]">
      <span className="text-sub">{k}</span>
      <span className="truncate text-right font-semibold">{v}</span>
    </div>
  )
}
