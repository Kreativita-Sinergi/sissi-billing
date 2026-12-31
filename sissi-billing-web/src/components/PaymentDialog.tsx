import { useQueryClient } from '@tanstack/react-query'
import { Banknote, CheckCircle2, CreditCard, Landmark, Printer, QrCode, Star, Wallet } from 'lucide-react'
import { motion } from 'motion/react'
import { useMemo, useState } from 'react'
import { errorMessage } from '@/api/client'
import { qk, useMembers, useQris, useSettings } from '@/api/hooks'
import { MemberPicker } from '@/components/MemberPicker'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { Fmt } from '@/lib/format'
import { printReceipt } from '@/lib/receipt'
import { playSound } from '@/lib/sound'
import { cn } from '@/lib/utils'
import type { PaymentMethod, Transaction } from '@/types/api'

export interface BillLine {
  label: string
  amount: number
  caption?: string
}

export interface PayInput {
  method: PaymentMethod
  paid: number
  discount: number
  memberId: string | null
  redeemPoints?: number
}

const METHODS: { value: PaymentMethod; label: string; icon: React.ReactNode }[] = [
  { value: 'cash', label: 'Tunai', icon: <Banknote /> },
  { value: 'qris', label: 'QRIS', icon: <QrCode /> },
  { value: 'transfer', label: 'Transfer', icon: <Landmark /> },
  { value: 'debit', label: 'Debit', icon: <CreditCard /> },
  { value: 'balance', label: 'Saldo', icon: <Wallet /> },
]

/**
 * Dialog pembayaran: rincian tagihan, diskon, metode bayar (termasuk saldo
 * member), uang diterima & kembalian, lalu layar sukses dengan cetak struk.
 * `onPay` menjalankan API (checkout sesi / jual F&B) dan mengembalikan transaksi.
 */
export function PaymentDialog(props: {
  open: boolean
  onOpenChange: (o: boolean) => void
  title: string
  subtitle?: string
  lines: BillLine[]
  /** Member yang sudah terhubung ke sesi (bisa diganti saat bayar pakai saldo). */
  memberId?: string | null
  /** Catatan di bawah rincian (mis. yang sudah dibayar di muka). */
  footnote?: string
  /** Label tombol bayar; default "Terima Rp…". */
  payLabel?: string
  onPay: (input: PayInput) => Promise<Transaction>
  onDone?: (trx: Transaction) => void
}) {
  return props.open ? <PaymentBody {...props} /> : null
}

function PaymentBody({ onOpenChange, title, subtitle, lines, memberId: initialMember, footnote, payLabel, onPay, onDone }: Parameters<typeof PaymentDialog>[0]) {
  const qc = useQueryClient()
  const settings = useSettings().data
  const qris = useQris(!!settings?.has_qris).data?.image
  const members = useMembers().data ?? []
  const memberOf = (id: string | null) => members.find((m) => m.id === id)
  const balanceOf = (id: string | null) => memberOf(id)?.balance ?? 0
  const [memberId, setMemberId] = useState<string | null>(initialMember ?? null)
  const [method, setMethod] = useState<PaymentMethod>(initialMember && balanceOf(initialMember) > 0 ? 'balance' : 'cash')
  const [discount, setDiscount] = useState(0)
  const [redeemPoints, setRedeemPoints] = useState(0)
  const [paid, setPaid] = useState(0)
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)
  const [done, setDone] = useState<Transaction | null>(null)

  const selectedMember = memberOf(memberId)
  const loyaltyEnabled = !!settings?.loyalty_enabled
  const pointValueRp = settings?.loyalty_point_value_rp ?? 500
  const availablePoints = selectedMember?.loyalty_points ?? 0

  const subtotal = lines.reduce((s, l) => s + l.amount, 0)
  const maxRedeemDiscount = Math.max(0, subtotal - discount)
  const maxUsefulPoints = pointValueRp > 0 ? Math.min(availablePoints, Math.ceil(maxRedeemDiscount / pointValueRp)) : 0
  const effectiveRedeemPoints = loyaltyEnabled && selectedMember ? Math.min(redeemPoints, maxUsefulPoints) : 0
  const pointsDiscount = Math.min(maxRedeemDiscount, effectiveRedeemPoints * pointValueRp)
  const totalDiscount = discount + pointsDiscount
  const afterDiscount = Math.max(0, subtotal - totalDiscount)
  const tax = Math.round((afterDiscount * (settings?.tax_percent ?? 0)) / 100)
  const total = afterDiscount + tax
  const change = paid - total

  const quick = useMemo(() => {
    const set = new Set<number>([total])
    for (const step of [5000, 10000, 20000, 50000, 100000]) set.add(Math.ceil(total / step) * step)
    return [...set].filter((v) => v >= total).sort((a, b) => a - b).slice(0, 5)
  }, [total])

  const close = () => {
    if (done) onDone?.(done)
    onOpenChange(false)
  }

  const pay = async () => {
    const amount = method === 'cash' ? paid : total
    if (method === 'cash' && amount < total) return setError('Uang diterima kurang dari total.')
    if (method === 'balance') {
      if (!memberId) return setError('Pilih member yang membayar.')
      if (balanceOf(memberId) < total) return setError('Saldo member tidak cukup.')
    }
    setLoading(true)
    setError(null)
    try {
      const trx = await onPay({ method, paid: amount, discount, memberId, redeemPoints: effectiveRedeemPoints })
      playSound('success')
      setDone(trx)
      void qc.invalidateQueries({ queryKey: qk.transactions })
      void qc.invalidateQueries({ queryKey: ['shift'] })
      void qc.invalidateQueries({ queryKey: qk.members })
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setLoading(false)
    }
  }

  if (done) {
    return (
      <Dialog open onOpenChange={(o) => !o && close()} title="Pembayaran berhasil" subtitle={done.number} icon={<CheckCircle2 />} tone="success" width={440}
        actions={
          <>
            <Button variant="outline" onClick={() => printReceipt(done, settings)}>
              <Printer /> Cetak Struk
            </Button>
            <Button onClick={close} autoFocus>Selesai</Button>
          </>
        }
      >
        <motion.div initial={{ scale: 0.92, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} className="mb-2 space-y-1.5 rounded-2xl bg-surface-alt p-4">
          <Row a="Total" b={Fmt.rupiah(done.total)} bold />
          <Row a={Fmt.paymentMethod(done.payment_method)} b={Fmt.rupiah(done.paid)} />
          {done.change_amount > 0 ? <Row a="Kembalian" b={Fmt.rupiah(done.change_amount)} big className="text-success" /> : null}
          {done.member_balance != null ? <Row a={`Sisa saldo ${done.member_name}`} b={Fmt.rupiah(done.member_balance)} big className="text-primary-dark" /> : null}
          {(done.points_earned ?? 0) > 0 ? <Row a="Poin didapat" b={`+${Fmt.number(done.points_earned ?? 0)} poin`} className="text-purple" /> : null}
          {done.member_points != null ? <Row a="Saldo poin member" b={`${Fmt.number(done.member_points)} poin`} muted /> : null}
        </motion.div>
      </Dialog>
    )
  }

  return (
    <Dialog open onOpenChange={(o) => !o && close()} title={title} subtitle={subtitle} icon={<Wallet />} width={860} closable={!loading}
      actions={
        <>
          <Button variant="outline" onClick={close} disabled={loading}>Batal</Button>
          <Button size="lg" loading={loading} onClick={pay}>{payLabel ? `${payLabel} · ${Fmt.rupiah(total)}` : `Terima ${Fmt.rupiah(total)}`}</Button>
        </>
      }
    >
      <div className="grid gap-5 pb-2 md:grid-cols-2">
        <div className="h-fit rounded-2xl bg-surface-alt p-4">
          <p className="mb-2 text-[13.5px] font-extrabold">Rincian</p>
          <div className="space-y-2">
            {lines.map((l, i) => (
              <div key={i} className="flex justify-between gap-3 text-[13.5px]">
                <div className="min-w-0">
                  <p className="truncate">{l.label}</p>
                  {l.caption ? <p className="text-[12px] text-muted">{l.caption}</p> : null}
                </div>
                <span className="tabular shrink-0 font-bold">{Fmt.rupiah(l.amount)}</span>
              </div>
            ))}
          </div>
          <div className="my-3 border-t border-line-strong" />
          <Row a="Subtotal" b={Fmt.rupiah(subtotal)} muted />
          {discount > 0 ? <Row a="Diskon" b={`-${Fmt.rupiah(discount)}`} className="text-success" /> : null}
          {pointsDiscount > 0 ? <Row a={`Tukar ${effectiveRedeemPoints} poin`} b={`-${Fmt.rupiah(pointsDiscount)}`} className="text-purple" /> : null}
          {tax > 0 ? <Row a={`Pajak ${settings?.tax_percent}%`} b={Fmt.rupiah(tax)} muted /> : null}
          <div className="mt-2 flex items-baseline justify-between">
            <span className="text-[15px] font-extrabold">Total</span>
            <span className="tabular text-[24px] font-extrabold text-primary-dark">{Fmt.rupiah(total)}</span>
          </div>
          {footnote ? <p className="mt-2 rounded-xl bg-success-light px-3 py-2 text-[12.5px] font-semibold text-success">{footnote}</p> : null}
        </div>

        <div className="space-y-4">
          <Field label="Metode bayar" as="div">
            <div className="grid grid-cols-5 gap-1 rounded-xl bg-surface-alt p-1">
              {METHODS.map((m) => (
                <button key={m.value} type="button" onClick={() => (setMethod(m.value), setError(null))}
                  className={cn('flex flex-col items-center gap-1 rounded-lg py-2 text-[12px] font-bold transition-all [&_svg]:size-[18px]', method === m.value ? 'bg-white text-primary-dark shadow-sm' : 'text-sub hover:text-ink')}>
                  {m.icon}
                  {m.label}
                </button>
              ))}
            </div>
          </Field>
          <Field label="Diskon (Rp)">
            <MoneyInput value={discount} onChange={(v) => setDiscount(Math.min(v, subtotal))} placeholder="0" />
          </Field>
          {loyaltyEnabled && method !== 'balance' ? (
            <Field label="Member (untuk poin loyalitas)" as="div">
              <MemberPicker value={memberId} onChange={(m) => (setMemberId(m?.id ?? null), setRedeemPoints(0))} />
            </Field>
          ) : null}
          {loyaltyEnabled && selectedMember && availablePoints > 0 && pointValueRp > 0 ? (
            <div className="rounded-xl border border-line bg-lilac/60 p-3">
              <div className="flex items-center justify-between gap-2">
                <span className="flex items-center gap-1.5 text-[12.5px] font-bold text-purple">
                  <Star className="size-4" /> Poin {selectedMember.name}: {Fmt.number(availablePoints)} poin
                </span>
                <button
                  type="button"
                  onClick={() => setRedeemPoints(effectiveRedeemPoints === maxUsefulPoints ? 0 : maxUsefulPoints)}
                  className="text-[12px] font-bold text-primary-dark hover:underline"
                >
                  {effectiveRedeemPoints === maxUsefulPoints && maxUsefulPoints > 0 ? 'Batalkan' : `Pakai maks (${maxUsefulPoints})`}
                </button>
              </div>
              <div className="mt-2 flex items-center gap-2">
                <Input
                  inputMode="numeric"
                  value={effectiveRedeemPoints === 0 ? '' : String(effectiveRedeemPoints)}
                  placeholder="Jumlah poin ditukar"
                  onChange={(e) => setRedeemPoints(Math.min(maxUsefulPoints, Number(e.target.value.replace(/\D/g, '')) || 0))}
                  className="h-9 bg-white"
                />
                <span className="tabular shrink-0 text-[12.5px] font-bold text-purple">-{Fmt.rupiah(pointsDiscount)}</span>
              </div>
              <p className="mt-1 text-[11.5px] text-sub">1 poin = potongan {Fmt.rupiah(pointValueRp)}</p>
            </div>
          ) : null}
          {method === 'balance' ? (
            <Field label="Member yang membayar" as="div">
              <MemberPicker value={memberId} onChange={(m) => setMemberId(m?.id ?? null)} minBalance={total} />
            </Field>
          ) : method === 'qris' && qris ? (
            <motion.div initial={{ opacity: 0, scale: 0.97 }} animate={{ opacity: 1, scale: 1 }} className="flex items-center gap-4 rounded-2xl border border-line bg-white p-3">
              <img src={qris} alt="QRIS" className="size-44 shrink-0 rounded-xl object-contain" />
              <div className="min-w-0">
                <p className="text-[12.5px] font-semibold text-sub">Minta pelanggan memindai QRIS ini</p>
                <p className="tabular mt-1 text-[24px] font-extrabold text-primary-dark">{Fmt.rupiah(total)}</p>
                <p className="mt-2 text-[12.5px] text-sub">Tekan <b>Terima</b> setelah notifikasi pembayaran masuk di HP / mesin EDC.</p>
              </div>
            </motion.div>
          ) : method !== 'cash' ? (
            <p className="rounded-xl bg-info-light px-4 py-3 text-[13.5px] font-semibold text-info">
              Pastikan pembayaran {Fmt.paymentMethod(method)} sebesar {Fmt.rupiah(total)} sudah masuk sebelum menekan Terima.
              {method === 'qris' ? ' Upload gambar QRIS di Pengaturan supaya QR tampil di sini.' : null}
            </p>
          ) : (
            <>
              <Field label="Uang diterima">
                <MoneyInput value={paid} onChange={setPaid} autoFocus onKeyDown={(e) => e.key === 'Enter' && void pay()} />
              </Field>
              <div className="flex flex-wrap gap-2">
                {quick.map((a) => (
                  <button key={a} type="button" onClick={() => setPaid(a)} className={cn('rounded-full border px-3.5 py-1.5 text-[13px] font-bold', paid === a ? 'border-primary bg-peach text-primary-dark' : 'border-line-strong hover:border-primary')}>
                    {a === total ? 'Uang pas' : Fmt.rupiah(a)}
                  </button>
                ))}
              </div>
              <div className={cn('flex items-center justify-between rounded-xl px-4 py-3', change >= 0 && paid > 0 ? 'bg-success-light' : 'bg-surface-alt')}>
                <span className="text-[14px] font-bold">Kembalian</span>
                <span className={cn('tabular text-[20px] font-extrabold', change < 0 && paid > 0 ? 'text-danger' : change >= 0 && paid > 0 ? 'text-success' : 'text-muted')}>
                  {paid === 0 ? '-' : change < 0 ? `Kurang ${Fmt.rupiah(-change)}` : Fmt.rupiah(change)}
                </span>
              </div>
            </>
          )}
          {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        </div>
      </div>
    </Dialog>
  )
}

function Row({ a, b, bold, big, muted, className }: { a: string; b: string; bold?: boolean; big?: boolean; muted?: boolean; className?: string }) {
  return (
    <div className={cn('flex items-baseline justify-between py-0.5 text-[14px]', className)}>
      <span className={cn(bold ? 'font-extrabold' : 'font-medium', muted && 'text-sub')}>{a}</span>
      <span className={cn('tabular font-extrabold', big ? 'text-[22px]' : 'text-[15px]')}>{b}</span>
    </div>
  )
}
