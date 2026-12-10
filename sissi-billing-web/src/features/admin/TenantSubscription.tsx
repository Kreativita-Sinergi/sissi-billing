import { useQueryClient } from '@tanstack/react-query'
import { BadgeDollarSign, CalendarCheck2, Plus, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput, Textarea } from '@/components/ui/input'
import { Chip, Segmented } from '@/components/ui/misc'
import { ErrorState, Spinner } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AdminTenantDetail, SubscriptionMethod } from '@/types/api'
import { addMonths, adminKeys, defaultPlan, deletePayment, isoToDateInput, paidAtIso, PAYMENT_METHODS, paymentMethodLabel, recordPayment, tenantStatus, useTenantPayments } from './admin'

const MONTH_CHIPS = [1, 3, 6, 12]

/** Langganan rental: status, catat pembayaran, dan riwayatnya. */
export function TenantSubscription({ tenant: t }: { tenant: AdminTenantDetail }) {
  const qc = useQueryClient()
  const payments = useTenantPayments(t.id)
  const [recording, setRecording] = useState(false)
  const [deleting, setDeleting] = useState<string | null>(null)
  const st = tenantStatus(t)
  const items = payments.data ?? []

  const remove = async (id: string, label: string) => {
    const ok = await confirm({
      title: 'Hapus pembayaran ini?',
      message: `${label}. Masa langganan dihitung ulang dari pembayaran yang tersisa. Pakai ini hanya untuk pembayaran yang salah catat.`,
      confirmLabel: 'Hapus pembayaran',
      danger: true,
    })
    if (!ok) return
    setDeleting(id)
    try {
      const res = await deletePayment(t.id, id)
      toast.success('Pembayaran dihapus', res?.tenant?.paid_until ? `Langganan sekarang s.d. ${Fmt.date(res.tenant.paid_until)}.` : 'Tidak ada langganan berbayar tersisa.')
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal menghapus', errorMessage(e))
    } finally {
      setDeleting(null)
    }
  }

  return (
    <div>
      <div className="flex flex-col gap-3 rounded-xl border border-line bg-surface-alt/50 p-3 sm:flex-row sm:items-center">
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-center gap-2">
            <Pill tone={st.tone}>{st.label}</Pill>
            {t.plan ? <span className="text-[13px] font-bold">Paket {t.plan}</span> : null}
          </div>
          <p className="mt-1 text-[12.5px] text-sub">
            {t.paid_until
              ? `${t.access === 'subscription_expired' ? 'Langganan berakhir' : 'Langganan berlaku sampai'} ${Fmt.dateTime(t.paid_until)}`
              : 'Belum ada pembayaran langganan tercatat.'}
          </p>
        </div>
        <Button onClick={() => setRecording(true)}>
          <Plus /> Catat pembayaran
        </Button>
      </div>

      <div className="mt-3">
        {payments.isPending ? (
          <div className="grid h-16 place-items-center"><Spinner /></div>
        ) : payments.isError ? (
          <ErrorState message={errorMessage(payments.error)} onRetry={() => void payments.refetch()} className="py-6" />
        ) : items.length === 0 ? (
          <p className="rounded-xl border border-dashed border-line-strong px-3 py-4 text-center text-[13px] text-sub">Riwayat pembayaran langganan akan tampil di sini.</p>
        ) : (
          <ul className="divide-y divide-line rounded-xl border border-line">
            {items.map((p) => {
              const label = `${Fmt.rupiah(p.amount)} · ${p.plan} (${p.months} bulan) · ${Fmt.date(p.paid_at)}`
              return (
                <li key={p.id} className="flex items-start gap-3 px-3 py-2.5">
                  <div className="grid size-8 shrink-0 place-items-center rounded-lg bg-success-light text-success"><BadgeDollarSign className="size-4" /></div>
                  <div className="min-w-0 flex-1">
                    <p className="flex flex-wrap items-baseline gap-x-2 text-[13.5px]">
                      <b className="tabular font-extrabold">{Fmt.rupiah(p.amount)}</b>
                      <span className="font-semibold">{p.plan} · {p.months} bulan</span>
                      <span className="text-[12px] text-sub">{paymentMethodLabel(p.method)}</span>
                    </p>
                    <p className="text-[12px] text-sub">
                      Dibayar {Fmt.date(p.paid_at)} · berlaku {Fmt.date(p.period_start)} – {Fmt.date(p.period_end)}
                    </p>
                    {p.note ? <p className="mt-0.5 text-[12.5px] break-words text-ink">“{p.note}”</p> : null}
                    <p className="text-[11.5px] text-muted">Dicatat {p.recorded_by || '-'} · {Fmt.dateTime(p.created_at)}</p>
                  </div>
                  <Button variant="ghost" size="icon-sm" aria-label="Hapus pembayaran" loading={deleting === p.id} disabled={!!deleting} onClick={() => void remove(p.id, label)}>
                    {deleting === p.id ? null : <Trash2 />}
                  </Button>
                </li>
              )
            })}
          </ul>
        )}
      </div>
      <RecordPaymentDialog tenant={recording ? t : null} onClose={() => setRecording(false)} />
    </div>
  )
}

/** Dirender hanya saat dibuka, jadi isian selalu mulai dari awal. */
function RecordPaymentDialog({ tenant, onClose }: { tenant: AdminTenantDetail | null; onClose: () => void }) {
  return tenant ? <RecordPaymentBody tenant={tenant} onClose={onClose} /> : null
}

function RecordPaymentBody({ tenant: t, onClose }: { tenant: AdminTenantDetail; onClose: () => void }) {
  const qc = useQueryClient()
  const today = isoToDateInput(new Date().toISOString())
  const [amount, setAmount] = useState(0)
  const [months, setMonths] = useState(1)
  const [plan, setPlan] = useState('')
  const [method, setMethod] = useState<SubscriptionMethod>('transfer')
  const [date, setDate] = useState(today)
  const [note, setNote] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)

  const validMonths = Number.isInteger(months) && months >= 1 && months <= 36
  const [now] = useState(() => Date.now())
  const current = t.paid_until ? Date.parse(t.paid_until) : NaN
  const base = Number.isNaN(current) || current < now ? new Date(now) : new Date(current)
  const until = validMonths ? addMonths(base, months) : null

  const submit = async () => {
    if (!validMonths) return setError('Jumlah bulan harus 1–36')
    if (amount < 0) return setError('Nominal tidak valid')
    const paidAt = paidAtIso(date)
    if (!paidAt) return setError('Tanggal bayar tidak valid')
    // Rp0 boleh (mis. bonus bulan gratis), tapi harus disengaja.
    if (
      amount === 0 &&
      !(await confirm({
        title: 'Catat tanpa nominal?',
        message: `Nominal masih Rp0. Lanjutkan bila ini memang perpanjangan gratis ${months} bulan untuk ${t.name}.`,
        confirmLabel: 'Ya, catat Rp0',
      }))
    )
      return
    setSaving(true)
    setError(null)
    try {
      const res = await recordPayment(t.id, { amount, months, plan: plan.trim() || undefined, method, paid_at: paidAt, note: note.trim() || undefined })
      toast.success('Pembayaran dicatat', res?.tenant?.paid_until ? `${t.name} berlangganan s.d. ${Fmt.date(res.tenant.paid_until)}.` : undefined)
      await qc.invalidateQueries({ queryKey: adminKeys.root })
      onClose()
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title="Catat pembayaran langganan"
      subtitle={t.name}
      icon={<BadgeDollarSign />}
      tone="success"
      width={560}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          <Button loading={saving} onClick={() => void submit()}>Simpan pembayaran</Button>
        </>
      }
    >
      <form className="space-y-3.5 pb-2" onSubmit={(e) => { e.preventDefault(); void submit() }}>
        <Field label="Nominal dibayar">
          <MoneyInput value={amount} onChange={setAmount} aria-label="Nominal dibayar" autoFocus />
        </Field>
        <Field label="Lama langganan" as="div" hint="1–36 bulan. Dihitung dari akhir langganan yang masih berjalan, atau dari hari ini.">
          <div className="flex flex-wrap items-center gap-2">
            {MONTH_CHIPS.map((m) => (
              <Chip key={m} selected={months === m} onClick={() => setMonths(m)}>
                {m === 12 ? '1 tahun' : `${m} bulan`}
              </Chip>
            ))}
            <div className="flex items-center gap-1.5">
              <Input type="number" min={1} max={36} className="h-9 w-[84px] text-[13.5px]" value={Number.isNaN(months) ? '' : months} onChange={(e) => setMonths(Math.trunc(Number(e.target.value)))} aria-label="Jumlah bulan" />
              <span className="text-[13px] font-semibold text-sub">bulan</span>
            </div>
          </div>
        </Field>
        <div className="grid gap-3.5 sm:grid-cols-2">
          <Field label="Nama paket" hint={`Kosong = "${validMonths ? defaultPlan(months) : 'Bulanan'}"`}>
            <Input value={plan} maxLength={50} placeholder={validMonths ? defaultPlan(months) : 'Bulanan'} onChange={(e) => setPlan(e.target.value)} />
          </Field>
          <Field label="Tanggal bayar">
            <Input type="date" value={date} max={today} onChange={(e) => setDate(e.target.value)} />
          </Field>
        </div>
        <Field label="Metode" as="div">
          <Segmented value={method} onChange={setMethod} options={PAYMENT_METHODS.map((m) => ({ value: m.value, label: m.label }))} />
        </Field>
        <Field label="Catatan (opsional)">
          <Textarea value={note} maxLength={500} rows={2} placeholder="Mis. nomor referensi transfer" onChange={(e) => setNote(e.target.value)} />
        </Field>
        <p className={cn('flex items-center gap-2 rounded-xl px-3 py-2.5 text-[13px] font-semibold', until ? 'bg-success-light text-success' : 'bg-surface-alt text-sub')}>
          <CalendarCheck2 className="size-4 shrink-0" />
          {until ? `Langganan akan berlaku sampai ±${Fmt.date(until)} dan status rental jadi aktif.` : 'Isi jumlah bulan 1–36.'}
        </p>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
