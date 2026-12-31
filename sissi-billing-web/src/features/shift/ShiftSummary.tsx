import { Printer, Wallet } from 'lucide-react'
import { useSettings } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Fmt } from '@/lib/format'
import { printShift } from '@/lib/receipt'
import { shiftTotalSales } from '@/lib/shift'
import { cn } from '@/lib/utils'
import type { Shift } from '@/types/api'

/** Rincian angka shift: penjualan per metode lalu alur kas laci. */
export function ShiftSummary({ shift, className }: { shift: Shift; className?: string }) {
  const row = (a: string, b: string, opts: { bold?: boolean; tone?: string } = {}) => (
    <div key={a} className="flex items-center justify-between gap-3 py-1 text-[13.5px]">
      <span className={opts.bold ? 'font-extrabold' : 'text-sub'}>{a}</span>
      <span className={cn('tabular', opts.bold ? 'font-extrabold' : 'font-bold', opts.tone)}>{b}</span>
    </div>
  )
  return (
    <div className={cn('rounded-[14px] bg-surface-alt p-4', className)}>
      {row('Transaksi', `${shift.transactions}${shift.voided > 0 ? ` (${shift.voided} batal)` : ''}`)}
      {Object.entries(shift.by_method ?? {}).map(([k, v]) => row(Fmt.paymentMethod(k), Fmt.rupiah(v)))}
      {row('Total penjualan', Fmt.rupiah(shiftTotalSales(shift)), { bold: true })}
      <div className="my-2 border-t border-dashed border-line-strong" />
      {row('Modal awal', Fmt.rupiah(shift.opening_cash))}
      {row('+ Penjualan tunai', Fmt.rupiah(shift.cash_sales))}
      {shift.topup_cash > 0 ? row('+ Isi ulang saldo tunai', Fmt.rupiah(shift.topup_cash)) : null}
      {shift.topup_non_cash > 0 ? row('Isi ulang non-tunai', Fmt.rupiah(shift.topup_non_cash)) : null}
      {row('Kas seharusnya', Fmt.rupiah(shift.expected_cash), { bold: true, tone: 'text-primary-dark' })}
      {shift.closing_cash != null ? row('Kas dihitung', Fmt.rupiah(shift.closing_cash), { bold: true }) : null}
    </div>
  )
}

/** Selisih kas: pas / lebih / kurang. */
export function DiffPill({ diff }: { diff: number | null }) {
  const d = diff ?? 0
  return <Pill tone={d === 0 ? 'success' : d > 0 ? 'info' : 'danger'}>{d === 0 ? 'Kas pas' : `${d > 0 ? '+' : '-'}${Fmt.rupiahCompact(Math.abs(d))}`}</Pill>
}

export function ShiftDetailDialog({ shift, onClose }: { shift: Shift | null; onClose: () => void }) {
  const settings = useSettings().data
  if (!shift) return null
  const diff = shift.difference ?? 0
  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Shift ${shift.user_name}`}
      subtitle={`${Fmt.dateTime(shift.opened_at)} – ${shift.closed_at ? Fmt.dateTime(shift.closed_at) : '…'}${shift.closed_by && shift.closed_by !== shift.user_name ? ` · ditutup ${shift.closed_by}` : ''}`}
      icon={<Wallet />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Tutup</Button>
          <Button variant="dark" onClick={() => printShift(shift, settings)}>
            <Printer /> Cetak
          </Button>
        </>
      }
    >
      <div className="space-y-3 pb-2">
        <ShiftSummary shift={shift} />
        {shift.difference != null ? (
          <div className={cn('flex items-center justify-between rounded-xl px-4 py-3 text-[14px] font-bold', diff === 0 ? 'bg-success-light text-success' : diff > 0 ? 'bg-info-light text-info' : 'bg-danger-light text-danger')}>
            <span>{diff === 0 ? 'Kas cocok' : diff > 0 ? 'Kas lebih' : 'Kas kurang'}</span>
            <span className="tabular">{diff === 0 ? Fmt.rupiah(0) : `${diff > 0 ? '+' : '-'}${Fmt.rupiah(Math.abs(diff))}`}</span>
          </div>
        ) : null}
        {shift.note ? <p className="rounded-xl border border-line px-4 py-2.5 text-[13px] text-sub">Catatan: {shift.note}</p> : null}
      </div>
    </Dialog>
  )
}
