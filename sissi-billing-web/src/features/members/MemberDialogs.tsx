import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { AlertTriangle, ArrowDownLeft, Hourglass, ArrowUpRight, Banknote, CreditCard, Gift, Landmark, Minus, PencilLine, Plus, QrCode, SlidersHorizontal, Star, Trash2, UserRound, UserRoundPlus, Wallet } from 'lucide-react'
import { motion } from 'motion/react'
import { useState, type ReactNode } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk, useCurrentShift, useSettings } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { Segmented, Switch } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import type { Member, MemberDetail, MemberLedger, MemberPointLedger, RedeemPointsResult } from '@/types/api'
import { ledgerTypeLabel, TOPUP_PRESETS, useMemberDetail } from './member-utils'
import { AdjustTimeDialog, BuyTimeDialog, TimeLedgerList } from './MemberTimeDialogs'

// Semua dialog di sini merender isinya hanya saat terbuka, jadi isian selalu
// mulai dari awal tanpa reset lewat useEffect.

// ---------------------------------------------------------------------------
// Member baru / ubah data

export function MemberFormDialog(props: { open: boolean; member?: Member | null; onOpenChange: (o: boolean) => void; onSaved?: (m: Member, created: boolean) => void; onDeleted?: () => void }) {
  return props.open ? <MemberFormBody {...props} /> : null
}

function MemberFormBody({ member, onOpenChange, onSaved, onDeleted }: { member?: Member | null; onOpenChange: (o: boolean) => void; onSaved?: (m: Member, created: boolean) => void; onDeleted?: () => void }) {
  const qc = useQueryClient()
  const owner = useIsOwner()
  const [name, setName] = useState(member?.name ?? '')
  const [phone, setPhone] = useState(member?.phone ?? '')
  const [code, setCode] = useState(member?.code ?? '')
  const [note, setNote] = useState(member?.note ?? '')
  const [active, setActive] = useState(member?.is_active ?? true)

  const save = useMutation({
    mutationFn: () => {
      const body = { name: name.trim(), phone: phone.trim(), code: code.trim(), note: note.trim(), is_active: active }
      return member ? api.put<Member>(`/members/${member.id}`, body) : api.post<Member>('/members', body)
    },
    onSuccess: (m) => {
      void qc.invalidateQueries({ queryKey: qk.members })
      toast.success(member ? 'Member diperbarui' : `Member ${m.code} terdaftar`)
      onOpenChange(false)
      onSaved?.(m, !member)
    },
    onError: (e) => toast.error('Gagal menyimpan', errorMessage(e)),
  })
  const remove = useMutation({
    mutationFn: () => api.del(`/members/${member!.id}`),
    onSuccess: () => {
      const id = member!.id
      toast.success('Member dihapus')
      onOpenChange(false)
      onDeleted?.()
      // Setelah dialog rincian tertutup: rincian member yang sudah dihapus
      // jangan dimuat ulang (404).
      setTimeout(() => {
        qc.removeQueries({ queryKey: qk.member(id), exact: true })
        void qc.invalidateQueries({ queryKey: qk.members })
      }, 0)
    },
    onError: (e) => toast.error('Gagal', errorMessage(e)),
  })

  const canDelete = !!member && owner
  const hasBalance = !!member && member.balance !== 0
  const submit = () => name.trim() && save.mutate()

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={member ? `Ubah ${member.name}` : 'Member baru'}
      subtitle={member ? `${member.code} · terdaftar ${Fmt.date(member.created_at)}` : 'Daftarkan pelanggan tetap supaya bisa deposit saldo dan dapat bonus isi ulang.'}
      icon={member ? <PencilLine /> : <UserRoundPlus />}
      width={480}
      actions={
        <>
          {canDelete ? (
            <Button
              variant="danger-soft"
              disabled={hasBalance}
              loading={remove.isPending}
              title={hasBalance ? 'Saldo harus Rp0 sebelum dihapus' : undefined}
              onClick={async () => {
                if (await confirm({ title: 'Hapus member?', message: 'Hanya bisa bila saldonya Rp0.', danger: true, confirmLabel: 'Hapus' })) remove.mutate()
              }}
            >
              <Trash2 /> Hapus
            </Button>
          ) : (
            <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          )}
          <Button loading={save.isPending} disabled={!name.trim()} onClick={submit}>
            Simpan
          </Button>
        </>
      }
    >
      <form
        className="space-y-4 pb-2"
        onSubmit={(e) => {
          e.preventDefault()
          submit()
        }}
      >
        <Field label="Nama">
          <Input value={name} onChange={(e) => setName(e.target.value)} autoFocus placeholder="Nama pelanggan" />
        </Field>
        <div className="grid grid-cols-[1fr_150px] gap-3">
          <Field label="No. HP / WhatsApp">
            <Input value={phone} onChange={(e) => setPhone(e.target.value)} inputMode="tel" placeholder="08…" />
          </Field>
          <Field label="Kode" hint={member ? undefined : 'Kosong = otomatis'}>
            <Input value={code} onChange={(e) => setCode(e.target.value)} placeholder="M0001" className="uppercase" />
          </Field>
        </div>
        <Field label="Catatan">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. suka main FIFA, langganan malam Minggu" />
        </Field>
        {member ? (
          <div className="flex items-center justify-between rounded-xl border border-line px-4 py-3">
            <div>
              <p className="text-[14px] font-bold">Aktif</p>
              <p className="text-[12.5px] text-sub">Member nonaktif tidak muncul di pilihan member kasir.</p>
            </div>
            <Switch checked={active} onCheckedChange={setActive} />
          </div>
        ) : null}
        {canDelete && hasBalance ? <p className="text-[12.5px] text-muted">Member hanya bisa dihapus bila saldonya Rp0 (sekarang {Fmt.rupiah(member!.balance)}).</p> : null}
        <button type="submit" hidden />
      </form>
    </Dialog>
  )
}

// ---------------------------------------------------------------------------
// Rincian member + riwayat saldo

export function MemberDetailDialog(props: { memberId: string | null; onClose: () => void }) {
  return props.memberId ? <MemberDetailBody id={props.memberId} onClose={props.onClose} /> : null
}

function MemberDetailBody({ id, onClose }: { id: string; onClose: () => void }) {
  const owner = useIsOwner()
  const settings = useSettings().data
  const q = useMemberDetail(id)
  const pointsQ = useQuery({
    queryKey: qk.memberPoints(id),
    queryFn: async () => list(await api.get<MemberPointLedger[]>(`/members/${id}/points`)),
  })
  const m = q.data
  const [dlg, setDlg] = useState<'edit' | 'topup' | 'adjust' | 'redeem' | 'buyTime' | 'adjustTime' | null>(null)
  const [histTab, setHistTab] = useState<'balance' | 'points' | 'time'>('balance')
  const timeLedger = m?.time_ledger ?? []
  const ledger = m?.ledger ?? []
  const pointLedger = pointsQ.data ?? []
  const loyaltyPts = m?.loyalty_points ?? 0

  return (
    <>
      <Dialog
        open
        onOpenChange={(o) => !o && onClose()}
        title={m?.name ?? 'Member'}
        subtitle={m ? `${m.code}${m.phone ? ` · ${m.phone}` : ''}` : undefined}
        icon={<UserRound />}
        width={660}
        actions={
          m ? (
            <>
              <Button variant="outline" onClick={() => setDlg('edit')}>
                <PencilLine /> Ubah data
              </Button>
              {owner ? (
                <Button variant="outline" onClick={() => setDlg('adjust')}>
                  <SlidersHorizontal /> Koreksi saldo
                </Button>
              ) : null}
              {settings?.loyalty_enabled && loyaltyPts > 0 ? (
                <Button variant="outline" onClick={() => setDlg('redeem')}>
                  <Gift /> Tukar poin
                </Button>
              ) : null}
              {owner ? (
                <Button variant="outline" onClick={() => setDlg('adjustTime')}>
                  <SlidersHorizontal /> Koreksi waktu
                </Button>
              ) : null}
              <Button variant="outline" onClick={() => setDlg('buyTime')}>
                <Hourglass /> Beli waktu
              </Button>
              <Button onClick={() => setDlg('topup')}>
                <Plus /> Isi ulang
              </Button>
            </>
          ) : undefined
        }
      >
        {q.isPending ? (
          <LoadingState className="h-[240px]" />
        ) : q.isError || !m ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : (
          <div className="space-y-5 pb-2">
            <div className="relative overflow-hidden rounded-[18px] bg-gradient-to-br from-charcoal to-charcoal-deep p-5 text-white">
              <div className="pointer-events-none absolute -top-10 -right-10 size-40 rounded-full bg-primary/25 blur-2xl" />
              <div className="relative flex flex-wrap items-end gap-5">
                <div className="min-w-0 flex-1">
                  <p className="flex items-center gap-2 text-[13px] text-white/70">
                    <Wallet className="size-4 text-primary" /> Saldo
                    {!m.is_active ? <Pill tone="danger">Nonaktif</Pill> : null}
                  </p>
                  <motion.p key={m.balance} initial={{ opacity: 0, scale: 0.95 }} animate={{ opacity: 1, scale: 1 }} className="tabular origin-left text-[32px] leading-tight font-extrabold">
                    {Fmt.rupiah(m.balance)}
                  </motion.p>
                  <p className="mt-1 text-[12px] text-white/60">
                    Member sejak {Fmt.date(m.created_at)}
                    {m.last_visit ? ` · terakhir datang ${Fmt.ago(m.last_visit)}` : ''}
                  </p>
                </div>
                <DarkStat label="Saldo waktu" value={Fmt.minutes(m.time_minutes ?? 0)} />
                <DarkStat label="Poin loyalitas" value={`${Fmt.number(loyaltyPts)} pt`} />
                <DarkStat label="Kunjungan" value={Fmt.number(m.visits)} />
                <DarkStat label="Total belanja" value={Fmt.rupiahCompact(m.total_spent)} />
              </div>
            </div>
            {m.note ? <p className="rounded-xl bg-surface-alt px-4 py-2.5 text-[13px] text-sub">📝 {m.note}</p> : null}

            <div>
              <div className="mb-3 flex items-center justify-between gap-2">
                <Segmented<'balance' | 'points' | 'time'>
                  value={histTab}
                  onChange={setHistTab}
                  options={[
                    { value: 'balance', label: `Riwayat saldo (${ledger.length})`, icon: <Wallet /> },
                    { value: 'time', label: `Saldo waktu (${timeLedger.length})`, icon: <Hourglass /> },
                    { value: 'points', label: `Riwayat poin (${pointLedger.length})`, icon: <Star /> },
                  ]}
                />
              </div>
              {histTab === 'time' ? (
                <TimeLedgerList items={timeLedger} />
              ) : histTab === 'balance' ? (
                ledger.length === 0 ? (
                  <p className="rounded-xl border border-dashed border-line-strong px-4 py-6 text-center text-[13.5px] text-sub">Belum ada mutasi saldo.</p>
                ) : (
                  <div>
                    {ledger.map((l, i) => (
                      <LedgerRow key={l.id} l={l} index={i} />
                    ))}
                  </div>
                )
              ) : pointLedger.length === 0 ? (
                <p className="rounded-xl border border-dashed border-line-strong px-4 py-6 text-center text-[13.5px] text-sub">Belum ada mutasi poin loyalitas.</p>
              ) : (
                <div>
                  {pointLedger.map((p) => {
                    const plus = p.delta >= 0
                    return (
                      <div key={p.id} className="flex items-center gap-3 border-b border-line py-2.5 last:border-0">
                        <div className={cn('grid size-[34px] shrink-0 place-items-center rounded-[10px] [&_svg]:size-4', plus ? 'bg-lilac text-purple' : 'bg-warning-light text-warning-dark')}>
                          <Star />
                        </div>
                        <div className="min-w-0 flex-1">
                          <p className="truncate text-[13px] font-semibold">{p.note || p.kind}</p>
                          <p className="truncate text-[12px] text-sub">
                            {Fmt.dateTime(p.created_at)}
                            {p.user_name ? ` · ${p.user_name}` : ''}
                          </p>
                        </div>
                        <div className="shrink-0 text-right">
                          <p className={cn('tabular text-[14px] font-bold', plus ? 'text-purple' : 'text-warning-dark')}>
                            {plus ? '+' : ''}
                            {Fmt.number(p.delta)} pt
                          </p>
                          <p className="tabular text-[11.5px] text-muted">sisa {Fmt.number(p.balance_after)} pt</p>
                        </div>
                      </div>
                    )
                  })}
                </div>
              )}
            </div>
          </div>
        )}
      </Dialog>
      {m ? (
        <>
          <MemberFormDialog open={dlg === 'edit'} member={m} onOpenChange={(o) => !o && setDlg(null)} onDeleted={onClose} />
          <TopupDialog open={dlg === 'topup'} member={m} onOpenChange={(o) => !o && setDlg(null)} />
          <AdjustBalanceDialog open={dlg === 'adjust'} member={m} onOpenChange={(o) => !o && setDlg(null)} />
          <RedeemPointsDialog open={dlg === 'redeem'} member={m} onOpenChange={(o) => !o && setDlg(null)} />
          <BuyTimeDialog open={dlg === 'buyTime'} member={m} onOpenChange={(o) => { if (!o) { setDlg(null); void q.refetch() } }} />
          <AdjustTimeDialog open={dlg === 'adjustTime'} member={m} onOpenChange={(o) => { if (!o) { setDlg(null); void q.refetch() } }} />
        </>
      ) : null}
    </>
  )
}

function DarkStat({ label, value }: { label: string; value: string }) {
  return (
    <div className="shrink-0 text-right">
      <p className="text-[12px] text-white/65">{label}</p>
      <p className="tabular text-[17px] font-extrabold">{value}</p>
    </div>
  )
}

function LedgerRow({ l, index }: { l: MemberLedger; index: number }) {
  const plus = l.amount >= 0
  const meta = [Fmt.dateTime(l.created_at), l.user_name, l.type === 'topup' && l.payment_method ? Fmt.paymentMethod(l.payment_method) : ''].filter(Boolean).join(' · ')
  return (
    <motion.div initial={{ opacity: 0, y: 4 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: Math.min(index, 12) * 0.02 }} className="flex items-center gap-3 border-b border-line py-2.5 last:border-0">
      <div className={cn('grid size-[34px] shrink-0 place-items-center rounded-[10px] [&_svg]:size-4', plus ? 'bg-success-light text-success' : 'bg-danger-light text-danger')}>{plus ? <ArrowDownLeft /> : <ArrowUpRight />}</div>
      <div className="min-w-0 flex-1">
        <p className="truncate text-[13px] font-bold">{l.note || ledgerTypeLabel(l.type)}</p>
        <p className="truncate text-[12px] text-sub">{meta}</p>
      </div>
      <div className="shrink-0 text-right">
        <p className={cn('tabular text-[14px] font-extrabold', plus ? 'text-success' : 'text-danger')}>
          {plus ? '+' : '-'}
          {Fmt.rupiah(Math.abs(l.amount))}
        </p>
        <p className="tabular text-[11.5px] text-muted">saldo {Fmt.rupiah(l.balance_after)}</p>
      </div>
    </motion.div>
  )
}

// ---------------------------------------------------------------------------
// Isi ulang saldo

type TopupMethod = 'cash' | 'qris' | 'transfer' | 'debit'

export function TopupDialog(props: { open: boolean; member: Member; onOpenChange: (o: boolean) => void }) {
  return props.open ? <TopupBody member={props.member} onOpenChange={props.onOpenChange} /> : null
}

function TopupBody({ member, onOpenChange }: { member: Member; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const shift = useCurrentShift().data
  const [amount, setAmount] = useState(0)
  const [bonus, setBonus] = useState(0)
  const [method, setMethod] = useState<TopupMethod>('cash')

  const m = useMutation({
    mutationFn: () => api.post<MemberDetail>(`/members/${member.id}/topup`, { amount, bonus, payment_method: method, note: '' }),
    onSuccess: (d) => {
      qc.setQueryData(qk.member(member.id), d)
      void qc.invalidateQueries({ queryKey: qk.members })
      void qc.invalidateQueries({ queryKey: ['shift'] })
      toast.success(`Saldo ${member.name} jadi ${Fmt.rupiah(d.balance)}`, `Terima ${Fmt.rupiah(amount)} ${Fmt.paymentMethod(method)}.`)
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal isi ulang', errorMessage(e)),
  })
  const submit = () => {
    if (amount < 1000) return toast.error('Isi nominal', 'Minimal isi ulang Rp1.000')
    m.mutate()
  }
  const enter = (e: React.KeyboardEvent) => e.key === 'Enter' && submit()

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title="Isi ulang saldo"
      subtitle={`${member.name} · saldo sekarang ${Fmt.rupiah(member.balance)}`}
      icon={<Wallet />}
      tone="success"
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button variant="success" loading={m.isPending} onClick={submit}>
            {amount === 0 ? 'Isi ulang' : `Terima ${Fmt.rupiah(amount)}`}
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <Field label="Uang yang dibayar">
          <MoneyInput value={amount} onChange={setAmount} autoFocus onKeyDown={enter} className="h-14 text-[22px]" />
        </Field>
        <div className="flex flex-wrap gap-2">
          {TOPUP_PRESETS.map(([v, b]) => {
            const on = amount === v && bonus === b
            return (
              <button
                key={v}
                type="button"
                onClick={() => {
                  setAmount(v)
                  setBonus(b)
                }}
                className={cn(
                  'rounded-xl border px-3 py-2 text-left transition-all',
                  on ? 'border-success bg-success-light' : 'border-line-strong bg-white hover:border-success hover:bg-success-light/50',
                )}
              >
                <span className="tabular block text-[13.5px] font-extrabold">{b === 0 ? Fmt.rupiah(v) : Fmt.rupiahCompact(v)}</span>
                {b > 0 ? <span className="block text-[11.5px] font-bold text-success">+ bonus {Fmt.rupiahCompact(b)}</span> : <span className="block text-[11.5px] text-muted">tanpa bonus</span>}
              </button>
            )
          })}
        </div>
        <Field label="Bonus saldo (opsional)" hint="Promo isi ulang — ditambahkan ke saldo tanpa dibayar">
          <MoneyInput value={bonus} onChange={setBonus} placeholder="0" onKeyDown={enter} />
        </Field>
        <div>
          <span className="mb-1.5 block text-[13px] font-bold">Dibayar dengan</span>
          <Segmented<TopupMethod>
            value={method}
            onChange={setMethod}
            className="flex w-full [&>button]:flex-1 [&>button]:justify-center [&>button]:py-2"
            options={[
              { value: 'cash', label: 'Tunai', icon: <Banknote /> },
              { value: 'qris', label: 'QRIS', icon: <QrCode /> },
              { value: 'transfer', label: 'Transfer', icon: <Landmark /> },
              { value: 'debit', label: 'Debit', icon: <CreditCard /> },
            ]}
          />
          {method === 'cash' && shift === null ? (
            <p className="mt-2 flex items-center gap-1.5 text-[12.5px] font-semibold text-warning-dark">
              <AlertTriangle className="size-3.5" /> Belum ada shift terbuka — uang tunai ini tidak masuk hitungan laci kas.
            </p>
          ) : null}
        </div>
        <div className="flex items-center gap-3 rounded-xl bg-success-light px-4 py-3.5">
          <div className="min-w-0 flex-1">
            <p className="text-[14px] font-bold">Saldo setelah isi ulang</p>
            {amount + bonus > 0 ? (
              <p className="tabular text-[12.5px] text-sub">
                {Fmt.rupiah(member.balance)} + {Fmt.rupiah(amount)}
                {bonus ? ` + bonus ${Fmt.rupiah(bonus)}` : ''}
              </p>
            ) : null}
          </div>
          <motion.span key={amount + bonus} initial={{ scale: 0.92 }} animate={{ scale: 1 }} className="tabular text-[20px] font-extrabold text-success">
            {Fmt.rupiah(member.balance + amount + bonus)}
          </motion.span>
        </div>
      </div>
    </Dialog>
  )
}

// ---------------------------------------------------------------------------
// Koreksi saldo (pemilik)

export function AdjustBalanceDialog(props: { open: boolean; member: Member; onOpenChange: (o: boolean) => void }) {
  return props.open ? <AdjustBody member={props.member} onOpenChange={props.onOpenChange} /> : null
}

function AdjustBody({ member, onOpenChange }: { member: Member; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const [add, setAdd] = useState<'add' | 'sub'>('add')
  const [amount, setAmount] = useState(0)
  const [note, setNote] = useState('')
  const delta = add === 'add' ? amount : -amount
  const after = member.balance + delta

  const m = useMutation({
    mutationFn: () => api.post<MemberDetail>(`/members/${member.id}/adjust`, { amount: delta, note: note.trim() }),
    onSuccess: (d) => {
      qc.setQueryData(qk.member(member.id), d)
      void qc.invalidateQueries({ queryKey: qk.members })
      toast.success('Saldo dikoreksi', `Saldo ${member.name} sekarang ${Fmt.rupiah(d.balance)}.`)
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal', errorMessage(e)),
  })
  const submit = () => {
    if (amount === 0 || !note.trim()) return toast.error('Lengkapi data', 'Isi nominal dan alasan koreksi.')
    m.mutate()
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title="Koreksi saldo"
      subtitle={`${member.name} · ${Fmt.rupiah(member.balance)}`}
      icon={<SlidersHorizontal />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={m.isPending} onClick={submit}>Simpan</Button>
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
        <Field label="Nominal">
          <MoneyInput value={amount} onChange={setAmount} autoFocus />
        </Field>
        <Field label="Alasan">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. salah input isi ulang" onKeyDown={(e) => e.key === 'Enter' && submit()} />
        </Field>
        {amount > 0 ? (
          <Preview negative={after < 0}>
            {after < 0 ? (
              <>Saldo tidak boleh minus — paling banyak dikurangi {Fmt.rupiah(member.balance)}.</>
            ) : (
              <>
                Saldo jadi <b className="tabular">{Fmt.rupiah(after)}</b> ({delta > 0 ? '+' : '-'}
                {Fmt.rupiah(amount)})
              </>
            )}
          </Preview>
        ) : null}
        <p className="text-[12.5px] text-muted">Koreksi tercatat di riwayat saldo atas nama Anda dan tidak masuk hitungan kas shift.</p>
      </div>
    </Dialog>
  )
}

function Preview({ negative, children }: { negative: boolean; children: ReactNode }) {
  return <div className={cn('rounded-xl px-4 py-3 text-[14px]', negative ? 'bg-danger-light text-danger' : 'bg-info-light text-info')}>{children}</div>
}

// ---------------------------------------------------------------------------
// Tukar poin loyalitas ke saldo / voucher

function RedeemPointsDialog(props: { open: boolean; member: Member; onOpenChange: (o: boolean) => void }) {
  return props.open ? <RedeemPointsBody member={props.member} onOpenChange={props.onOpenChange} /> : null
}

function RedeemPointsBody({ member, onOpenChange }: { member: Member; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const settings = useSettings().data
  const maxPts = member.loyalty_points ?? 0
  const pointValue = settings?.loyalty_point_value_rp ?? 500
  const [points, setPoints] = useState(maxPts)
  const [mode, setMode] = useState<'balance' | 'voucher'>('balance')
  const [note, setNote] = useState('')

  const redeem = useMutation({
    mutationFn: () => api.post<RedeemPointsResult>(`/members/${member.id}/redeem-points`, { points, mode, note: note.trim() }),
    onSuccess: (res) => {
      void qc.invalidateQueries({ queryKey: qk.member(member.id) })
      void qc.invalidateQueries({ queryKey: qk.memberPoints(member.id) })
      void qc.invalidateQueries({ queryKey: qk.members })
      toast.success(
        mode === 'balance' ? `Ditukar ke saldo ${Fmt.rupiah(res.value_rp)}` : `Voucher ${res.voucher_code} dibuat`,
        `Sisa poin ${member.name}: ${Fmt.number(res.points_after)} poin.`,
      )
      onOpenChange(false)
    },
    onError: (e) => toast.error('Gagal menukar poin', errorMessage(e)),
  })

  const valueRp = points * pointValue

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title="Tukar Poin Loyalitas"
      subtitle={`${member.name} · tersedia ${Fmt.number(maxPts)} poin (1 poin = ${Fmt.rupiah(pointValue)})`}
      icon={<Gift />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={redeem.isPending} disabled={points < 1 || points > maxPts} onClick={() => redeem.mutate()}>
            Tukar {Fmt.number(points)} Poin
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <Segmented<'balance' | 'voucher'>
          value={mode}
          onChange={setMode}
          className="flex w-full [&>button]:flex-1 [&>button]:justify-center [&>button]:py-2"
          options={[
            { value: 'balance', label: 'Tambah ke Saldo', icon: <Wallet /> },
            { value: 'voucher', label: 'Voucher Hadiah', icon: <Gift /> },
          ]}
        />
        <Field label="Jumlah poin ditukar" hint={`Maksimal ${Fmt.number(maxPts)} poin`}>
          <Input
            inputMode="numeric"
            value={points === 0 ? '' : String(points)}
            onChange={(e) => setPoints(Math.min(maxPts, Number(e.target.value.replace(/\D/g, '')) || 0))}
            autoFocus
          />
        </Field>
        <Field label="Catatan (opsional)">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. tukar poin mingguan" />
        </Field>
        <div className="flex items-center justify-between rounded-xl bg-lilac px-4 py-3 text-purple">
          <span className="text-[13.5px] font-semibold">{mode === 'balance' ? 'Masuk saldo deposit' : 'Nilai voucher'}</span>
          <span className="tabular text-[20px] font-bold">{Fmt.rupiah(valueRp)}</span>
        </div>
      </div>
    </Dialog>
  )
}
