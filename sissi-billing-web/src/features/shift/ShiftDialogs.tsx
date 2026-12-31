import { useMutation, useQueryClient } from '@tanstack/react-query'
import { LockKeyhole, Printer, Wallet as Vault } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useCurrentShift, useSettings } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, MoneyInput, Textarea } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Tooltip } from '@/components/ui/misc'
import { Fmt } from '@/lib/format'
import { printShift } from '@/lib/receipt'
import { shiftTotalSales } from '@/lib/shift'
import { cn } from '@/lib/utils'
import type { Shift } from '@/types/api'

// Isi dialog hanya dirender saat terbuka, jadi isian otomatis kosong lagi
// setiap kali dibuka (tanpa reset lewat useEffect).
export function OpenShiftDialog(props: { open: boolean; onOpenChange: (o: boolean) => void }) {
  return props.open ? <OpenShiftBody onOpenChange={props.onOpenChange} /> : null
}

function OpenShiftBody({ onOpenChange }: { onOpenChange: (o: boolean) => void }) {
  const open = true
  const qc = useQueryClient()
  const [cash, setCash] = useState(0)
  const [note, setNote] = useState('')
  const m = useMutation({
    mutationFn: () => api.post<Shift>('/shifts/open', { opening_cash: cash, note }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['shift'] })
      void qc.invalidateQueries({ queryKey: qk.shifts })
      toast.success('Shift dibuka', 'Semua pembayaran tercatat di shift ini.')
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal membuka shift', errorMessage(e)),
  })
  return (
    <Dialog
      open={open}
      onOpenChange={onOpenChange}
      title="Buka shift"
      subtitle="Hitung uang di laci kas sebelum mulai melayani."
      icon={<Vault />}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={m.isPending} onClick={() => m.mutate()}>Buka shift</Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <Field label="Modal awal di laci" hint="Uang kembalian yang ada di laci saat ini">
          <MoneyInput value={cash} onChange={setCash} autoFocus />
        </Field>
        <Field label="Catatan (opsional)">
          <Textarea value={note} onChange={(e) => setNote(e.target.value)} rows={2} />
        </Field>
      </div>
    </Dialog>
  )
}

export function CloseShiftDialog(props: { shift: Shift; open: boolean; onOpenChange: (o: boolean) => void }) {
  return props.open ? <CloseShiftBody shift={props.shift} onOpenChange={props.onOpenChange} /> : null
}

function CloseShiftBody({ shift, onOpenChange }: { shift: Shift; onOpenChange: (o: boolean) => void }) {
  const open = true
  const qc = useQueryClient()
  const settings = useSettings().data
  const [cash, setCash] = useState(0)
  const [note, setNote] = useState('')
  const diff = cash - shift.expected_cash
  const m = useMutation({
    mutationFn: () => api.post<Shift>('/shifts/close', { closing_cash: cash, note }),
    onSuccess: (closed) => {
      void qc.invalidateQueries({ queryKey: ['shift'] })
      void qc.invalidateQueries({ queryKey: qk.shifts })
      toast.success('Shift ditutup', closed.difference ? `Selisih kas ${Fmt.rupiah(closed.difference)}` : 'Kas cocok.')
      onOpenChange(false)
      printShift(closed, settings)
    },
    onError: (e) => toast.error('Gagal menutup shift', errorMessage(e)),
  })
  const rows: [string, number, boolean?][] = [
    ['Modal awal', shift.opening_cash],
    ['Penjualan tunai', shift.cash_sales],
    ...(shift.topup_cash > 0 ? ([['Isi ulang saldo tunai', shift.topup_cash]] as [string, number][]) : []),
    ['Kas seharusnya', shift.expected_cash, true],
  ]
  return (
    <Dialog
      open={open}
      onOpenChange={onOpenChange}
      title="Tutup shift"
      subtitle={`Dibuka ${Fmt.dateTime(shift.opened_at)} oleh ${shift.user_name} · ${shift.transactions} transaksi`}
      icon={<LockKeyhole />}
      width={500}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={m.isPending} onClick={() => m.mutate()}>
            <Printer /> Tutup & cetak
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <div className="rounded-xl bg-surface-alt p-4 text-[13.5px]">
          {Object.entries(shift.by_method ?? {}).map(([k, v]) => (
            <div key={k} className="flex justify-between py-0.5">
              <span className="text-sub">{Fmt.paymentMethod(k)}</span>
              <span className="tabular font-bold">{Fmt.rupiah(v)}</span>
            </div>
          ))}
          <div className="my-2 border-t border-dashed border-line-strong" />
          {rows.map(([k, v, bold]) => (
            <div key={k} className={cn('flex justify-between py-0.5', bold && 'text-[15px] font-extrabold')}>
              <span className={bold ? '' : 'text-sub'}>{k}</span>
              <span className="tabular font-bold">{Fmt.rupiah(v)}</span>
            </div>
          ))}
        </div>
        <Field label="Uang di laci sekarang" hint="Hitung semua uang tunai di laci, termasuk modal awal">
          <MoneyInput value={cash} onChange={setCash} autoFocus />
        </Field>
        {cash > 0 ? (
          <div className={cn('rounded-xl px-4 py-3 text-[14px] font-bold', diff === 0 ? 'bg-success-light text-success' : diff > 0 ? 'bg-info-light text-info' : 'bg-danger-light text-danger')}>
            {diff === 0 ? 'Kas cocok 👍' : `Selisih ${diff > 0 ? '+' : ''}${Fmt.rupiah(diff)} ${diff > 0 ? '(lebih)' : '(kurang)'}`}
          </div>
        ) : null}
        <Field label="Catatan (opsional)">
          <Textarea value={note} onChange={(e) => setNote(e.target.value)} rows={2} />
        </Field>
      </div>
    </Dialog>
  )
}

/** Pill shift di top bar: buka/tutup laci kas dari mana saja. */
export function ShiftPill() {
  const shift = useCurrentShift().data
  const [openDlg, setOpenDlg] = useState(false)
  return (
    <>
      <Tooltip content={shift ? `Shift dibuka ${Fmt.time(shift.opened_at)} · kas seharusnya ${Fmt.rupiah(shift.expected_cash)}. Klik untuk tutup shift.` : 'Laci kas belum dibuka. Klik untuk membuka shift.'}>
        <button
          onClick={() => setOpenDlg(true)}
          className={cn('inline-flex items-center gap-2 rounded-xl px-3 py-2 text-[13px] font-bold whitespace-nowrap', shift ? 'bg-success-light text-success' : 'bg-primary-light text-primary-dark')}
        >
          <Vault className={cn('size-4', !shift && 'animate-pulse-soft')} />
          {shift ? `Shift ${shift.user_name} · ${Fmt.rupiahCompact(shiftTotalSales(shift))}` : 'Buka shift'}
        </button>
      </Tooltip>
      {shift ? <CloseShiftDialog shift={shift} open={openDlg} onOpenChange={setOpenDlg} /> : <OpenShiftDialog open={openDlg} onOpenChange={setOpenDlg} />}
    </>
  )
}
