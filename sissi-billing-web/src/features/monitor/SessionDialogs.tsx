import { useQueryClient } from '@tanstack/react-query'
import { ArrowLeftRight, CalendarDays, Clock3, Coffee, CookingPot, Cookie, CupSoda, Hourglass, Infinity as InfinityIcon, Info, MessageSquare, Minus, Package, PlayCircle, Plus, Search, Timer, TimerReset, UserRound, Wallet } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { useState, type ReactNode } from 'react'
import { errorMessage } from '@/api/client'
import { packagesFor, useMembers, usePackages, useProducts, useSettings } from '@/api/hooks'
import { MemberPicker } from '@/components/MemberPicker'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, Textarea } from '@/components/ui/input'
import { Chip, Segmented } from '@/components/ui/misc'
import { EmptyState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { useNow } from '@/hooks/useNow'
import { liveRemainingSeconds } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { isPackageOpen, packageWindowLabel } from '@/lib/packageWindow'
import { stationKind } from '@/lib/stationKind'
import { cn } from '@/lib/utils'
import { sortStations, useRealtime } from '@/store/realtime'
import type { Product, Station } from '@/types/api'
import { sessionActions, type StartInput } from './actions'
import { dueLines, packageLines } from './billLines'
import { ExtendPaymentDialog, StartPaymentDialog } from './Checkout'
import { hasSpecialRate, priceFor } from './helpers'
import { ChoiceCard } from './parts'

interface DialogProps {
  station: Station
  onClose: () => void
}

const grid = 'grid grid-cols-2 gap-2.5 sm:grid-cols-3'

// ── Mulai sesi ──────────────────────────────────────────────────────────────

type StartMode = 'package' | 'custom' | 'open' | 'member'

export function StartSessionDialog({ station: s, onClose }: DialogProps) {
  const packages = packagesFor(usePackages().data ?? [], s.console_type)
  const now = useNow(15_000)
  // Paket di luar jam berlakunya tetap terlihat, tapi tidak bisa dipilih.
  const open = packages.filter((p) => isPackageOpen(p, now))
  const [mode, setMode] = useState<StartMode>('package')
  const [packageId, setPackageId] = useState<string | null>(null)
  const [minutes, setMinutes] = useState(60)
  const [customText, setCustomText] = useState('60')
  const [customer, setCustomer] = useState('')
  const [note, setNote] = useState('')
  const [memberId, setMemberId] = useState<string | null>(null)
  const [showMember, setShowMember] = useState(false)
  const [loading, setLoading] = useState(false)
  // Input sesi yang sedang dibayar di muka (dialog bayar tampil).
  const [paying, setPaying] = useState<StartInput | null>(null)
  const prepayDefault = !!useSettings().data?.prepay_packages
  // Mode saldo member: 0 = pakai semua saldo waktu.
  const [takeMinutes, setTakeMinutes] = useState(0)
  const member = (useMembers().data ?? []).find((m) => m.id === memberId) ?? null
  const memberTime = member?.time_minutes ?? 0
  const take = takeMinutes > 0 ? Math.min(takeMinutes, memberTime) : memberTime

  const selected = mode === 'package' ? (open.find((p) => p.id === packageId) ?? open[0] ?? null) : null
  const dur = mode === 'package' ? selected?.duration_minutes : mode === 'custom' ? minutes : mode === 'member' ? take : undefined
  const price = mode === 'package' ? selected?.price : mode === 'custom' ? priceFor(minutes, s.price_per_hour) : mode === 'member' ? 0 : undefined
  const endsAt = dur != null ? new Date(now + dur * 60_000) : null
  const special = hasSpecialRate(s)
  const next = s.next_booking
  const clash = next != null && (endsAt ?? new Date(now + 3600_000)).getTime() > Date.parse(next.start_at)

  // Paket & durasi bebas bisa dibayar di muka; argo dan saldo member tidak.
  const canPrepay = mode === 'package' || mode === 'custom'

  const input = (): StartInput | null => {
    if (mode === 'package' && !selected) {
      if (packages.length > 0) toast.error('Tidak ada paket yang berlaku sekarang', 'Pakai Durasi bebas atau Argo, atau tunggu jam paketnya.')
      else toast.error('Belum ada paket', 'Tambahkan paket di menu Stasiun & Tarif, atau pakai mode Argo.')
      return null
    }
    if (mode === 'custom' && minutes < 1) return null
    if (mode === 'member' && (!member || memberTime <= 0)) {
      toast.error(member ? 'Saldo waktu kosong' : 'Pilih member', member ? 'Beli paket waktu untuk member ini di menu Member & Saldo.' : 'Mode ini memakai saldo waktu milik member.')
      return null
    }
    return {
      mode: mode === 'open' ? 'open' : 'package',
      packageId: mode === 'package' ? selected?.id : undefined,
      minutes: mode === 'custom' ? minutes : mode === 'member' && takeMinutes > 0 ? take : undefined,
      memberTime: mode === 'member',
      customer: customer.trim(),
      note: note.trim(),
      memberId,
    }
  }

  const start = async () => {
    const i = input()
    if (!i) return
    setLoading(true)
    const ok = await sessionActions.start(s, i)
    setLoading(false)
    if (ok) onClose()
  }

  const payFirst = () => {
    const i = input()
    if (i) setPaying(i)
  }

  if (paying) {
    const lines =
      mode === 'package' && selected
        ? packageLines(selected)
        : [
            {
              label: `Sewa · Durasi bebas ${Fmt.minutes(minutes)}`,
              amount: priceFor(minutes, s.price_per_hour),
              caption: special ? 'Perkiraan; server menghitung ulang sesuai tarif yang berlaku' : `${Fmt.rupiah(s.price_per_hour)}/jam`,
            },
          ]
    return <StartPaymentDialog station={s} input={paying} lines={lines} onBack={() => setPaying(null)} onDone={onClose} />
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Mulai sesi ${s.name}`}
      subtitle={`${s.console_type} · ${s.rate_plan_name} · ${Fmt.rupiah(s.price_per_hour)}/jam${special ? ` (${s.active_rate_name}, normal ${Fmt.rupiah(s.base_price_per_hour)})` : ''}`}
      icon={<PlayCircle />}
      width={680}
      actions={
        canPrepay && prepayDefault ? (
          <>
            <Button variant="outline" onClick={onClose}>Batal</Button>
            <Button variant="outline" loading={loading} onClick={() => void start()}>Mulai, bayar nanti</Button>
            <Button onClick={payFirst}>
              <Wallet /> Bayar & Mulai
            </Button>
          </>
        ) : (
          <>
            <Button variant="outline" onClick={onClose}>Batal</Button>
            {canPrepay ? (
              <Button variant="outline" onClick={payFirst}>
                <Wallet /> Bayar di muka
              </Button>
            ) : null}
            <Button loading={loading} onClick={() => void start()}>
              {loading ? null : <PlayCircle />} Mulai Sekarang
            </Button>
          </>
        )
      }
    >
      <Segmented<StartMode>
        className="flex w-full [&>button]:flex-1 [&>button]:justify-center"
        value={mode}
        onChange={setMode}
        options={[
          { value: 'package', label: 'Paket', icon: <Package /> },
          { value: 'custom', label: 'Durasi bebas', icon: <Timer /> },
          { value: 'open', label: 'Argo (bayar akhir)', icon: <InfinityIcon /> },
          { value: 'member', label: 'Saldo member', icon: <Hourglass /> },
        ]}
      />
      <div className="mt-4">
        <AnimatePresence mode="wait" initial={false}>
          <motion.div key={mode} initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -6 }} transition={{ duration: 0.16 }}>
            {mode === 'package' ? (
              packages.length === 0 ? (
                <EmptyState icon={<Package />} title="Belum ada paket untuk konsol ini" className="py-8" />
              ) : (
                <div className={grid}>
                  {packages.map((p) => {
                    const comboText = p.items && p.items.length > 0 ? `Kombo: ${p.items.map((it) => `${it.qty}× ${it.product_name}`).join(', ')}` : ''
                    const closed = !isPackageOpen(p, now)
                    const hours = packageWindowLabel(p)
                    return (
                      <ChoiceCard
                        key={p.id}
                        disabled={closed}
                        selected={p.id === selected?.id}
                        onClick={() => setPackageId(p.id)}
                        title={p.items && p.items.length > 0 ? `${p.name} · Kombo` : p.name}
                        subtitle={
                          <>
                            {comboText || `${Fmt.minutes(p.duration_minutes)}${p.console_type === '' ? ' · semua konsol' : ''}`}
                            {hours ? <span className="mt-0.5 block font-semibold text-info">{closed ? `Berlaku ${hours}` : hours}</span> : null}
                          </>
                        }
                        trailing={Fmt.rupiah(p.price)}
                      />
                    )
                  })}
                </div>
              )
            ) : mode === 'custom' ? (
              <div>
                <div className="flex flex-wrap gap-2">
                  {[30, 45, 60, 90, 120, 180, 240].map((m) => (
                    <Chip key={m} selected={minutes === m} onClick={() => (setMinutes(m), setCustomText(String(m)))}>
                      {Fmt.minutes(m)}
                    </Chip>
                  ))}
                </div>
                <Field label="Durasi (menit)" className="mt-3" hint={`Harga mengikuti tarif ${Fmt.rupiah(s.price_per_hour)}/jam.`}>
                  <div className="relative">
                    <Input
                      inputMode="numeric"
                      value={customText}
                      onChange={(e) => {
                        const t = e.target.value.replace(/\D/g, '').slice(0, 4)
                        setCustomText(t)
                        setMinutes(Math.min(1440, Number(t) || 0))
                      }}
                      className="tabular pr-20 font-bold"
                    />
                    <span className="pointer-events-none absolute top-1/2 right-3.5 -translate-y-1/2 text-[13px] font-semibold text-sub">menit</span>
                  </div>
                </Field>
              </div>
            ) : mode === 'member' ? (
              <div className="space-y-3">
                <Field label="Member">
                  <MemberPicker
                    value={memberId}
                    onChange={(m) => {
                      setMemberId(m?.id ?? null)
                      setTakeMinutes(0)
                      if (m) setCustomer(m.name)
                    }}
                  />
                </Field>
                {member ? (
                  memberTime > 0 ? (
                    <div>
                      <p className="mb-2 text-[13px] font-bold">Saldo waktu {member.name}: {Fmt.minutes(memberTime)} · pakai</p>
                      <div className="flex flex-wrap gap-2">
                        <Chip selected={takeMinutes === 0} onClick={() => setTakeMinutes(0)}>
                          Semua ({Fmt.minutes(memberTime)})
                        </Chip>
                        {[30, 60, 120, 180].filter((m) => m < memberTime).map((m) => (
                          <Chip key={m} selected={takeMinutes === m} onClick={() => setTakeMinutes(m)}>
                            {Fmt.minutes(m)}
                          </Chip>
                        ))}
                      </div>
                      <p className="mt-2 text-[12.5px] text-sub">Bila dihentikan lebih awal, sisa waktunya kembali ke saldo member dan bisa dipakai kapan saja.</p>
                    </div>
                  ) : (
                    <div className="flex gap-3 rounded-[14px] bg-warning-light p-4 text-warning-dark">
                      <Info className="mt-0.5 size-5 shrink-0" />
                      <p className="text-[13.5px] font-semibold">{member.name} belum punya saldo waktu. Beli paket waktu di menu Member & Saldo.</p>
                    </div>
                  )
                ) : null}
              </div>
            ) : (
              <div className="flex gap-3 rounded-[14px] bg-info-light p-4 text-info">
                <Info className="mt-0.5 size-5 shrink-0" />
                <p className="text-[13.5px] leading-relaxed font-semibold">
                  Timer berjalan naik tanpa batas. Tagihan dihitung saat distop: {Fmt.rupiah(s.price_per_hour)}/jam, dibulatkan per menit sesuai tarif {s.rate_plan_name}.
                </p>
              </div>
            )}
          </motion.div>
        </AnimatePresence>
      </div>

      <div className="mt-4">
        {mode === 'member' ? null : showMember || memberId ? (
          <Field label="Member (opsional)">
            <MemberPicker
              value={memberId}
              onChange={(m) => {
                setMemberId(m?.id ?? null)
                if (m) setCustomer(m.name)
              }}
            />
          </Field>
        ) : (
          <button type="button" onClick={() => setShowMember(true)} className="flex items-center gap-2 text-[13px] font-bold text-primary-dark hover:underline">
            <UserRound className="size-4" /> Hubungkan member (opsional)
          </button>
        )}
      </div>
      <div className="mt-3 grid grid-cols-2 gap-2.5">
        <Field label="Nama pelanggan (opsional)">
          <Input value={customer} onChange={(e) => setCustomer(e.target.value)} placeholder="mis. Budi" />
        </Field>
        <Field label="Catatan (opsional)">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. stik kedua" />
        </Field>
      </div>

      {next && clash ? (
        <div className="mt-3.5 flex gap-2.5 rounded-xl bg-warning-light p-3 text-warning-dark">
          <CalendarDays className="mt-0.5 size-[18px] shrink-0" />
          <p className="text-[12.5px] leading-snug font-bold">
            {s.name} sudah dibooking {next.customer_name} jam {Fmt.time(next.start_at)}. Pastikan sesi ini selesai sebelum itu, atau pindahkan pemain ke stasiun lain.
          </p>
        </div>
      ) : null}

      <div className="mt-4 mb-2 grid grid-cols-3 gap-3 rounded-2xl bg-gradient-to-br from-charcoal to-charcoal-deep p-4">
        <Summary label="Durasi" value={dur == null ? 'Bebas' : Fmt.minutes(dur)} />
        <Summary label="Selesai sekitar" value={endsAt == null ? 'Saat distop' : Fmt.time(endsAt)} />
        <Summary
          label="Bayar"
          value={mode === 'member' ? 'Sudah dibayar' : price == null ? `${Fmt.rupiah(s.price_per_hour)}/jam` : `${mode === 'custom' && special ? '≈ ' : ''}${Fmt.rupiah(price)}`}
          accent
        />
      </div>
    </Dialog>
  )
}

function Summary({ label, value, accent }: { label: string; value: string; accent?: boolean }) {
  return (
    <div className="min-w-0">
      <p className="text-[12px] text-white/65">{label}</p>
      <AnimatePresence mode="wait" initial={false}>
        <motion.p key={value} initial={{ opacity: 0, y: 4 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -4 }} transition={{ duration: 0.14 }} className={cn('tabular truncate text-[17px] font-extrabold', accent ? 'text-primary-dark' : 'text-white')}>
          {value}
        </motion.p>
      </AnimatePresence>
    </div>
  )
}

// ── Tambah waktu ────────────────────────────────────────────────────────────

export function ExtendSessionDialog({ station: s, onClose }: DialogProps) {
  const session = s.session
  const now = useNow()
  const packages = packagesFor(usePackages().data ?? [], s.console_type, now)
  const [custom, setCustom] = useState(true)
  const [minutes, setMinutes] = useState(30)
  const [packageId, setPackageId] = useState<string | null>(null)
  const [fromMember, setFromMember] = useState(false)
  const [loading, setLoading] = useState(false)
  const [paying, setPaying] = useState(false)
  const member = (useMembers().data ?? []).find((m) => m.id === session?.member_id) ?? null
  const memberTime = member?.time_minutes ?? 0
  if (!session) return null

  const pkg = packages.find((p) => p.id === packageId)
  const addMinutes = fromMember ? memberTime : custom ? minutes : (pkg?.duration_minutes ?? 0)
  const addPrice = fromMember ? 0 : custom ? priceFor(minutes, session.price_per_hour) : (pkg?.price ?? 0)
  const ended = session.status === 'ended'
  const remaining = ended ? 0 : (liveRemainingSeconds(session, now) ?? 0)
  const newEnd = new Date(now + (remaining + addMinutes * 60) * 1000)

  const extendInput = fromMember ? { memberTime: true } : custom ? { minutes } : { packageId: packageId ?? undefined }
  // Sesi bayar di muka: tambah waktu bisa langsung dibayar (bersama kekurangan lain).
  const canPay = !!session.prepaid && !fromMember && addMinutes > 0

  const submit = async () => {
    setLoading(true)
    const ok = await sessionActions.extend(s, extendInput)
    setLoading(false)
    if (ok) onClose()
  }

  if (paying) {
    const lines = [
      ...dueLines(session),
      { label: `Tambah ${custom ? Fmt.minutes(minutes) : (pkg?.name ?? '')}`, amount: addPrice, caption: custom ? `${Fmt.rupiah(session.price_per_hour)}/jam` : Fmt.minutes(addMinutes) },
    ]
    return <ExtendPaymentDialog station={s} input={custom ? { minutes } : { packageId: packageId ?? undefined }} lines={lines} onBack={() => setPaying(false)} onDone={onClose} />
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Tambah waktu ${s.name}`}
      subtitle={ended ? 'Waktu sudah habis — tambah waktu untuk membuka layar TV lagi' : `Sisa ${Fmt.duration(remaining)}`}
      icon={<TimerReset />}
      width={640}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          {canPay ? (
            <>
              <Button variant="outline" loading={loading} onClick={() => void submit()}>Tambah, bayar nanti</Button>
              <Button onClick={() => setPaying(true)}>
                <Wallet /> Bayar & Tambah {Fmt.minutes(addMinutes)}
              </Button>
            </>
          ) : (
            <Button loading={loading} disabled={addMinutes === 0} onClick={() => void submit()}>
              {addMinutes === 0 ? 'Pilih durasi' : fromMember ? `Tambah ${Fmt.minutes(addMinutes)} dari saldo member` : `Tambah ${Fmt.minutes(addMinutes)} · ${Fmt.rupiah(addPrice)}`}
            </Button>
          )}
        </>
      }
    >
      {member && memberTime > 0 ? (
        <div className="mb-4">
          <ChoiceCard
            selected={fromMember}
            onClick={() => setFromMember(true)}
            title={`Saldo waktu ${member.name}`}
            subtitle={`Pakai semua sisa ${Fmt.minutes(memberTime)}`}
            trailing="Rp0"
          />
        </div>
      ) : null}
      <p className="mb-2 text-[13px] font-bold">Cepat</p>
      <div className="flex flex-wrap gap-2">
        {[15, 30, 45, 60, 90, 120].map((m) => (
          <Chip key={m} selected={!fromMember && custom && minutes === m} onClick={() => (setFromMember(false), setCustom(true), setMinutes(m))}>
            +{Fmt.minutes(m)} · {Fmt.rupiahCompact(priceFor(m, session.price_per_hour))}
          </Chip>
        ))}
      </div>
      {packages.length > 0 ? (
        <>
          <p className="mt-4 mb-2 text-[13px] font-bold">Atau pakai paket</p>
          <div className={grid}>
            {packages.map((p) => (
              <ChoiceCard
                key={p.id}
                selected={!fromMember && !custom && packageId === p.id}
                onClick={() => (setFromMember(false), setCustom(false), setPackageId(p.id))}
                title={p.name}
                subtitle={Fmt.minutes(p.duration_minutes)}
                trailing={Fmt.rupiah(p.price)}
              />
            ))}
          </div>
        </>
      ) : null}
      <div className="mt-4 mb-2 flex items-center gap-2.5 rounded-[14px] bg-peach p-3.5">
        <Clock3 className="size-[18px] shrink-0 text-primary" />
        <p className="text-[13.5px] font-bold">
          {addMinutes === 0 ? 'Pilih durasi tambahan' : `Selesai baru sekitar jam ${Fmt.time(newEnd)} · total paket ${Fmt.minutes(session.booked_minutes + addMinutes)}`}
        </p>
      </div>
    </Dialog>
  )
}

// ── Pesan F&B ke sesi ───────────────────────────────────────────────────────

function productIcon(category: string) {
  const c = category.toLowerCase()
  if (c.includes('minum')) return <CupSoda />
  if (c.includes('snack') || c.includes('camil')) return <Cookie />
  if (c.includes('kopi')) return <Coffee />
  return <CookingPot />
}

export function OrderDialog({ station: s, onClose }: DialogProps) {
  const qc = useQueryClient()
  const products = (useProducts().data ?? []).filter((p) => p.is_active)
  const [cart, setCart] = useState<Record<string, number>>({})
  const [category, setCategory] = useState('Semua')
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(false)
  const categories = ['Semua', ...new Set(products.map((p) => p.category))]
  const session = s.session
  if (!session) return null

  const q = search.trim().toLowerCase()
  const visible = products.filter((p) => (category === 'Semua' || p.category === category) && p.name.toLowerCase().includes(q))
  const entries = Object.entries(cart).filter(([, n]) => n > 0)
  const total = entries.reduce((a, [id, n]) => a + (products.find((p) => p.id === id)?.price ?? 0) * n, 0)
  const count = entries.reduce((a, [, n]) => a + n, 0)
  const setQty = (id: string, n: number) => setCart((c) => ({ ...c, [id]: Math.max(0, n) }))

  const submit = async () => {
    setLoading(true)
    for (const [id, n] of entries) {
      try {
        await sessionActions.addOrder(session, id, n)
        setCart((c) => ({ ...c, [id]: 0 }))
      } catch (e) {
        toast.error('Gagal menambah pesanan', errorMessage(e))
        setLoading(false)
        await sessionActions.afterOrders(session)
        return
      }
    }
    await sessionActions.afterOrders(session)
    void qc.invalidateQueries({ queryKey: ['products'] })
    toast.success(`${count} item ditambahkan`, `Masuk ke tagihan ${s.name}.`)
    setLoading(false)
    onClose()
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Pesanan untuk ${s.name}`}
      subtitle="Masuk ke tagihan sesi dan dibayar bersama sewa"
      icon={<Coffee />}
      width={780}
      closable={!loading}
      actions={
        <>
          <Button variant="outline" onClick={onClose} disabled={loading}>Batal</Button>
          <Button loading={loading} disabled={count === 0} onClick={() => void submit()}>
            {count === 0 ? 'Pilih produk' : `Tambahkan ${count} item · ${Fmt.rupiah(total)}`}
          </Button>
        </>
      }
    >
      <div className="sticky top-0 z-10 -mx-1 bg-white px-1 pb-3">
        <Input icon={<Search />} placeholder="Cari menu…" value={search} onChange={(e) => setSearch(e.target.value)} autoFocus />
        <div className="mt-2.5 flex flex-wrap gap-2">
          {categories.map((c) => (
            <Chip key={c} selected={category === c} onClick={() => setCategory(c)}>
              {c}
            </Chip>
          ))}
        </div>
      </div>
      {visible.length === 0 ? (
        <EmptyState icon={<Coffee />} title="Produk tidak ditemukan" className="py-10" />
      ) : (
        <div className="grid grid-cols-2 gap-2.5 pb-2 sm:grid-cols-3 lg:grid-cols-4">
          {visible.map((p, i) => (
            <motion.div key={p.id} initial={{ opacity: 0, scale: 0.96 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: Math.min(i, 20) * 0.015, duration: 0.18 }}>
              <ProductTile product={p} qty={cart[p.id] ?? 0} onChange={(n) => setQty(p.id, n)} />
            </motion.div>
          ))}
        </div>
      )}
    </Dialog>
  )
}

function ProductTile({ product: p, qty, onChange }: { product: Product; qty: number; onChange: (n: number) => void }) {
  const soldOut = p.stock != null && p.stock <= 0
  const max = p.stock ?? 999
  return (
    <div
      onClick={() => !soldOut && qty < max && onChange(qty + 1)}
      className={cn(
        'rounded-[14px] border p-3 transition-all select-none',
        soldOut ? 'cursor-not-allowed opacity-45' : 'cursor-pointer',
        qty > 0 ? 'border-primary bg-primary-light ring-1 ring-primary' : 'border-line bg-white hover:border-primary-soft',
      )}
    >
      <div className="flex items-center justify-between gap-2">
        <span className="grid size-[34px] place-items-center rounded-[10px] bg-surface-alt text-primary [&_svg]:size-[18px]">{productIcon(p.category)}</span>
        {p.stock != null ? <Pill tone={soldOut ? 'danger' : p.stock <= 5 ? 'warning' : 'neutral'}>{soldOut ? 'Habis' : `Stok ${p.stock}`}</Pill> : null}
      </div>
      {/* Klik tombol nama diteruskan ke ubin; tombol asli supaya bisa lewat keyboard. */}
      <button type="button" disabled={soldOut} className="mt-2.5 block max-w-full truncate rounded-md text-left text-[13.5px] font-bold">
        {p.name}
      </button>
      <p className="text-[12.5px] font-semibold text-sub">{Fmt.rupiah(p.price)}</p>
      <AnimatePresence initial={false}>
        {qty > 0 ? (
          <motion.div initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} className="overflow-hidden">
            <div className="flex items-center pt-2">
              <Step onClick={() => onChange(qty - 1)} icon={<Minus />} label="Kurangi" />
              <span className="tabular flex-1 text-center text-[15px] font-extrabold">{qty}</span>
              <Step onClick={qty >= max ? undefined : () => onChange(qty + 1)} icon={<Plus />} label="Tambah" />
            </div>
          </motion.div>
        ) : null}
      </AnimatePresence>
    </div>
  )
}

function Step({ onClick, icon, label }: { onClick?: () => void; icon: ReactNode; label: string }) {
  return (
    <button
      type="button"
      aria-label={label}
      disabled={!onClick}
      onClick={(e) => {
        e.stopPropagation()
        onClick?.()
      }}
      className="grid size-7 place-items-center rounded-full border border-line bg-white text-primary-dark disabled:opacity-40 [&_svg]:size-3.5"
    >
      {icon}
    </button>
  )
}

// ── Pindah stasiun ──────────────────────────────────────────────────────────

export function MoveSessionDialog({ station: s, onClose, onMoved }: DialogProps & { onMoved: (target: Station) => void }) {
  const stations = useRealtime((st) => st.stations)
  // Sesi hanya bisa dipindah ke stasiun sejenis (PlayStation ↔ PlayStation, PC ↔ PC).
  const targets = sortStations(stations).filter((t) => t.id !== s.id && t.status === 'idle' && stationKind(t) === stationKind(s))
  const [moving, setMoving] = useState<string | null>(null)
  const move = async (t: Station) => {
    setMoving(t.id)
    const ok = await sessionActions.move(s, t)
    setMoving(null)
    if (ok) onMoved(t)
  }
  return (
    <Dialog open onOpenChange={(o) => !o && onClose()} title={`Pindahkan ${s.name}`} subtitle="Timer, paket, dan pesanan ikut pindah. Tarif tetap tarif awal." icon={<ArrowLeftRight />} width={560}>
      {targets.length === 0 ? (
        <EmptyState icon={<ArrowLeftRight />} title="Tidak ada stasiun kosong" className="py-8" />
      ) : (
        <div className="grid grid-cols-2 gap-2.5 pb-4 sm:grid-cols-3">
          {targets.map((t) => (
            <ChoiceCard
              key={t.id}
              selected={moving === t.id}
              disabled={moving != null}
              onClick={() => void move(t)}
              title={t.name}
              subtitle={`${t.console_type} · ${Fmt.rupiah(t.price_per_hour)}/jam`}
            />
          ))}
        </div>
      )}
    </Dialog>
  )
}

// ── Pesan ke TV ─────────────────────────────────────────────────────────────

const QUICK_MESSAGES = ['Pesanan sedang diantar 🍜', 'Waktu hampir habis, mau tambah?', 'Mohon jaga stik ya 🙏', 'Silakan ke kasir']

export function SendMessageDialog({ station: s, onClose }: DialogProps) {
  const [text, setText] = useState('')
  const [loading, setLoading] = useState(false)
  const device = s.device
  if (!device) return null
  const send = async () => {
    const t = text.trim()
    if (!t) return
    setLoading(true)
    const ok = await sessionActions.message(device.id, t)
    setLoading(false)
    if (ok) onClose()
  }
  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={`Pesan ke ${s.name}`}
      subtitle="Muncul sebagai banner di layar TV"
      icon={<MessageSquare />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          <Button loading={loading} disabled={!text.trim()} onClick={() => void send()}>Kirim</Button>
        </>
      }
    >
      <Textarea
        autoFocus
        rows={2}
        maxLength={200}
        value={text}
        placeholder="Tulis pesan…"
        onChange={(e) => setText(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault()
            void send()
          }
        }}
      />
      <p className="mt-1 text-right text-[12px] text-muted">{text.length}/200</p>
      <div className="mt-1 mb-2 flex flex-wrap gap-2">
        {QUICK_MESSAGES.map((t) => (
          <Chip key={t} selected={text === t} onClick={() => setText(t)}>
            {t}
          </Chip>
        ))}
      </div>
    </Dialog>
  )
}
