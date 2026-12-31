import { useMutation, useQueryClient } from '@tanstack/react-query'
import { AlertTriangle, Banknote, CreditCard, Hourglass, Landmark, Minus, Plus, QrCode, SlidersHorizontal, Wallet } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useCurrentShift, usePackages } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { Chip, Segmented } from '@/components/ui/misc'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { hasWindow } from '@/lib/packageWindow'
import { cn } from '@/lib/utils'
import type { Member, MemberTimeLedger, Transaction } from '@/types/api'
import { ChoiceCard } from '@/features/monitor/parts'

// Saldo waktu main member: dibeli di sini (masuk transaksi & laporan),
// dipakai dari Monitor → Mulai sesi → "Saldo member".

type BuyMethod = 'cash' | 'qris' | 'transfer' | 'debit' | 'balance'

export function BuyTimeDialog(props: { open: boolean; member: Member; onOpenChange: (o: boolean) => void }) {
  return props.open ? <BuyTimeBody member={props.member} onOpenChange={props.onOpenChange} /> : null
}

function BuyTimeBody({ member, onOpenChange }: { member: Member; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const shift = useCurrentShift().data
  // Paket Kombo berisi F&B dan paket berjam hanya untuk jam tertentu: tidak
  // bisa disimpan sebagai saldo waktu.
  const packages = (usePackages().data ?? []).filter((p) => p.is_active && !(p.items && p.items.length > 0) && !hasWindow(p))
  const [packageId, setPackageId] = useState<string | null>(null)
  const [custom, setCustom] = useState(false)
  const [minutes, setMinutes] = useState(60)
  const [price, setPrice] = useState(0)
  const [method, setMethod] = useState<BuyMethod>('cash')
  const [paid, setPaid] = useState(0)

  const pkg = custom ? null : (packages.find((p) => p.id === packageId) ?? null)
  const addMinutes = custom ? minutes : (pkg?.duration_minutes ?? 0)
  const total = custom ? price : (pkg?.price ?? 0)
  const short = method === 'cash' && paid > 0 && paid < total
  const balanceShort = method === 'balance' && member.balance < total

  const m = useMutation({
    mutationFn: () =>
      api.post<Transaction>(`/members/${member.id}/time`, {
        ...(custom ? { minutes, price } : { package_id: pkg?.id }),
        payment_method: method,
        paid: method === 'cash' ? paid || total : total,
      }),
    onSuccess: (trx) => {
      void qc.invalidateQueries({ queryKey: qk.members })
      void qc.invalidateQueries({ queryKey: qk.transactions })
      void qc.invalidateQueries({ queryKey: ['shift'] })
      toast.success(`Saldo waktu ${member.name} jadi ${Fmt.minutes(trx.member_time_minutes ?? 0)}`, `${trx.number} · ${Fmt.rupiah(trx.total)}`)
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal', errorMessage(e)),
  })

  const submit = () => {
    if (addMinutes <= 0) return toast.error('Pilih paket', 'Pilih paket waktu atau isi menit sendiri.')
    if (short) return toast.error('Uang kurang', `Total ${Fmt.rupiah(total)}`)
    m.mutate()
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title="Beli saldo waktu"
      subtitle={`${member.name} · sisa ${Fmt.minutes(member.time_minutes ?? 0)}`}
      icon={<Hourglass />}
      width={620}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={m.isPending} disabled={addMinutes <= 0 || balanceShort} onClick={submit}>
            {addMinutes <= 0 ? 'Pilih paket' : `Beli ${Fmt.minutes(addMinutes)} · ${Fmt.rupiah(total)}`}
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-3">
          {packages.map((p) => (
            <ChoiceCard
              key={p.id}
              selected={!custom && pkg?.id === p.id}
              onClick={() => (setCustom(false), setPackageId(p.id))}
              title={p.name}
              subtitle={`${Fmt.minutes(p.duration_minutes)}${p.console_type ? ` · ${p.console_type}` : ''}`}
              trailing={Fmt.rupiah(p.price)}
            />
          ))}
          <ChoiceCard selected={custom} onClick={() => setCustom(true)} title="Isi sendiri" subtitle="Menit & harga bebas" />
        </div>
        {custom ? (
          <div className="grid grid-cols-2 gap-3">
            <Field label="Durasi (menit)">
              <Input inputMode="numeric" value={minutes || ''} onChange={(e) => setMinutes(Math.min(100000, Number(e.target.value.replace(/\D/g, '')) || 0))} className="tabular font-bold" />
            </Field>
            <Field label="Harga">
              <MoneyInput value={price} onChange={setPrice} />
            </Field>
          </div>
        ) : null}
        <div>
          <span className="mb-1.5 block text-[13px] font-bold">Dibayar dengan</span>
          <Segmented<BuyMethod>
            value={method}
            onChange={setMethod}
            className="flex w-full [&>button]:flex-1 [&>button]:justify-center [&>button]:py-2"
            options={[
              { value: 'cash', label: 'Tunai', icon: <Banknote /> },
              { value: 'qris', label: 'QRIS', icon: <QrCode /> },
              { value: 'transfer', label: 'Transfer', icon: <Landmark /> },
              { value: 'debit', label: 'Debit', icon: <CreditCard /> },
              { value: 'balance', label: 'Saldo', icon: <Wallet /> },
            ]}
          />
          {method === 'balance' ? (
            <p className={cn('mt-2 text-[12.5px] font-semibold', balanceShort ? 'text-danger' : 'text-sub')}>
              Saldo {member.name} {Fmt.rupiah(member.balance)}
              {balanceShort ? ' — tidak cukup' : ''}
            </p>
          ) : null}
          {method === 'cash' && shift === null ? (
            <p className="mt-2 flex items-center gap-1.5 text-[12.5px] font-semibold text-warning-dark">
              <AlertTriangle className="size-3.5" /> Belum ada shift terbuka — uang tunai ini tidak masuk hitungan laci kas.
            </p>
          ) : null}
        </div>
        {method === 'cash' && total > 0 ? (
          <Field label="Uang diterima" hint={paid > total ? `Kembalian ${Fmt.rupiah(paid - total)}` : 'Kosongkan bila uang pas'}>
            <MoneyInput value={paid} onChange={setPaid} placeholder={String(total)} />
          </Field>
        ) : null}
        <div className="flex items-center gap-3 rounded-xl bg-peach px-4 py-3.5">
          <p className="min-w-0 flex-1 text-[14px] font-bold">Saldo waktu setelah beli</p>
          <span className="tabular text-[20px] font-extrabold text-primary-dark">{Fmt.minutes((member.time_minutes ?? 0) + addMinutes)}</span>
        </div>
        <p className="text-[12.5px] text-muted">Dipakai dari Monitor → Mulai sesi → Saldo member. Sisa waktu yang tidak terpakai saat sesi dihentikan kembali ke member.</p>
      </div>
    </Dialog>
  )
}

export function AdjustTimeDialog(props: { open: boolean; member: Member; onOpenChange: (o: boolean) => void }) {
  return props.open ? <AdjustTimeBody member={props.member} onOpenChange={props.onOpenChange} /> : null
}

function AdjustTimeBody({ member, onOpenChange }: { member: Member; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const [add, setAdd] = useState<'add' | 'sub'>('add')
  const [minutes, setMinutes] = useState(0)
  const [note, setNote] = useState('')
  const current = member.time_minutes ?? 0
  const delta = add === 'add' ? minutes : -minutes
  const after = current + delta

  const m = useMutation({
    mutationFn: () => api.post<Member>(`/members/${member.id}/time/adjust`, { minutes: delta, note: note.trim() }),
    onSuccess: (d) => {
      void qc.invalidateQueries({ queryKey: qk.members })
      toast.success('Saldo waktu dikoreksi', `${member.name} sekarang ${Fmt.minutes(d.time_minutes ?? 0)}.`)
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal', errorMessage(e)),
  })
  const submit = () => {
    if (minutes === 0 || !note.trim()) return toast.error('Lengkapi data', 'Isi menit dan alasan koreksi.')
    m.mutate()
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title="Koreksi saldo waktu"
      subtitle={`${member.name} · ${Fmt.minutes(current)}`}
      icon={<SlidersHorizontal />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={m.isPending} disabled={after < 0} onClick={submit}>Simpan</Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <Segmented<'add' | 'sub'>
          value={add}
          onChange={setAdd}
          className="flex w-full [&>button]:flex-1 [&>button]:justify-center [&>button]:py-2"
          options={[
            { value: 'add', label: 'Tambah', icon: <Plus /> },
            { value: 'sub', label: 'Kurangi', icon: <Minus /> },
          ]}
        />
        <div className="flex flex-wrap gap-2">
          {[15, 30, 60, 120].map((v) => (
            <Chip key={v} selected={minutes === v} onClick={() => setMinutes(v)}>
              {Fmt.minutes(v)}
            </Chip>
          ))}
        </div>
        <Field label="Menit">
          <Input inputMode="numeric" value={minutes || ''} onChange={(e) => setMinutes(Number(e.target.value.replace(/\D/g, '')) || 0)} className="tabular font-bold" />
        </Field>
        <Field label="Alasan">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. kompensasi PC error" onKeyDown={(e) => e.key === 'Enter' && submit()} />
        </Field>
        {minutes > 0 ? (
          <div className={cn('rounded-xl px-4 py-3 text-[14px]', after < 0 ? 'bg-danger-light text-danger' : 'bg-info-light text-info')}>
            {after < 0 ? `Paling banyak dikurangi ${Fmt.minutes(current)}.` : `Saldo waktu jadi ${Fmt.minutes(after)}.`}
          </div>
        ) : null}
      </div>
    </Dialog>
  )
}

const TIME_KIND: Record<string, string> = { buy: 'Beli waktu', use: 'Dipakai main', return: 'Sisa kembali', adjust: 'Koreksi', void: 'Pembelian dibatalkan' }

export function TimeLedgerList({ items }: { items: MemberTimeLedger[] }) {
  if (items.length === 0) return <p className="rounded-xl border border-dashed border-line-strong px-4 py-6 text-center text-[13.5px] text-sub">Belum ada mutasi saldo waktu.</p>
  return (
    <div>
      {items.map((l) => {
        const plus = l.delta_minutes >= 0
        return (
          <div key={l.id} className="flex items-center gap-3 border-b border-line py-2.5 last:border-0">
            <div className={cn('grid size-[34px] shrink-0 place-items-center rounded-[10px] [&_svg]:size-4', plus ? 'bg-success-light text-success' : 'bg-peach text-primary')}>
              <Hourglass />
            </div>
            <div className="min-w-0 flex-1">
              <p className="truncate text-[13px] font-bold">{l.note || TIME_KIND[l.kind] || l.kind}</p>
              <p className="truncate text-[12px] text-sub">
                {TIME_KIND[l.kind] ?? l.kind} · {Fmt.dateTime(l.created_at)}
                {l.user_name ? ` · ${l.user_name}` : ''}
              </p>
            </div>
            <div className="shrink-0 text-right">
              <p className={cn('tabular text-[14px] font-extrabold', plus ? 'text-success' : 'text-primary-dark')}>
                {plus ? '+' : '-'}
                {Fmt.minutes(Math.abs(l.delta_minutes))}
              </p>
              <p className="tabular text-[11.5px] text-muted">sisa {Fmt.minutes(l.balance_after)}</p>
            </div>
          </div>
        )
      })}
    </div>
  )
}
