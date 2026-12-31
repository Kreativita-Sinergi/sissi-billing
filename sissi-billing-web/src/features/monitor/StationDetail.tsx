import * as RD from '@radix-ui/react-dialog'
import { useQuery } from '@tanstack/react-query'
import { AlarmClock, AlertTriangle, ArrowLeftRight, Coffee, Gamepad2, Info, Lock, MessageSquare, Monitor, MoreVertical, Pause, Play, Power, RotateCcw, ScanEye, Square, TimerReset, Trash2, Tv, Unlink, Wallet, X, Zap } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { useRef, type ReactNode } from 'react'
import { api } from '@/api/client'
import { packagesFor, usePackages } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Menu } from '@/components/ui/menu'
import { Spinner } from '@/components/ui/states'
import { usePcCommand } from '@/features/devices/deviceUtils'
import { deviceNoun, isPcStation, stationKind } from '@/lib/stationKind'
import { useNow } from '@/hooks/useNow'
import { isPackage, isPrepaid, liveDue, livePlayedSeconds, liveRemainingSeconds, liveTotal, sessionProgress } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { packageWindowLabel } from '@/lib/packageWindow'
import { cn } from '@/lib/utils'
import { useRealtime } from '@/store/realtime'
import type { Session, SessionEvent, Station } from '@/types/api'
import { sessionActions, sessionKey } from './actions'
import { hasSpecialRate } from './helpers'
import { ConsoleChip, ProgressRing, StatusPill } from './parts'
import { useMonitorUi } from './store'

/** Panel detail stasiun yang meluncur dari kanan. */
export function StationDetailSheet() {
  const id = useMonitorUi((s) => s.detailId)
  const close = useMonitorUi((s) => s.closeDetail)
  // Saat dialog lain (mulai, tambah waktu, bayar…) terbuka di atas panel,
  // panel tidak boleh ikut tertutup oleh klik/escape di dialog itu.
  const dialogOpen = useMonitorUi((s) => s.dialog != null)
  // Panel non-modal tanpa Trigger: Radix tidak tahu fokus harus kembali ke mana.
  const opener = useRef<HTMLElement | null>(null)
  return (
    <RD.Root open={id != null} onOpenChange={(o) => !o && !dialogOpen && close()} modal={false}>
      <AnimatePresence>
        {id != null ? (
          <RD.Portal forceMount key="sheet">
            <motion.div
              key="overlay"
              className="fixed inset-0 z-40 bg-charcoal-deep/25"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              onClick={() => !dialogOpen && close()}
            />
            <RD.Content
              forceMount
              asChild
              onInteractOutside={(e) => e.preventDefault()}
              onEscapeKeyDown={(e) => dialogOpen && e.preventDefault()}
              onOpenAutoFocus={() => {
                opener.current = document.activeElement as HTMLElement | null
              }}
              onCloseAutoFocus={(e) => {
                e.preventDefault()
                opener.current?.focus({ preventScroll: true })
              }}
              aria-describedby={undefined}
            >
              <motion.div
                key="panel"
                initial={{ x: '100%' }}
                animate={{ x: 0 }}
                exit={{ x: '100%' }}
                transition={{ type: 'tween', duration: 0.32, ease: [0.22, 1, 0.36, 1] }}
                className="fixed top-0 right-0 z-40 flex h-full w-[480px] max-w-[100vw] flex-col bg-page shadow-[var(--shadow-pop)] outline-none"
              >
                <Panel stationId={id} onClose={close} />
              </motion.div>
            </RD.Content>
          </RD.Portal>
        ) : null}
      </AnimatePresence>
    </RD.Root>
  )
}

function Panel({ stationId, onClose }: { stationId: string; onClose: () => void }) {
  const station = useRealtime((s) => s.stations[stationId])
  if (!station) {
    return (
      <div className="grid flex-1 place-items-center text-sub">
        <RD.Title className="sr-only">Stasiun</RD.Title>
        Stasiun tidak ditemukan
      </div>
    )
  }
  return (
    <>
      <Header station={station} onClose={onClose} />
      <div className="thin-scroll min-h-0 flex-1 overflow-y-auto px-[22px] pt-1 pb-6">
        {station.session ? <SessionDetail station={station} session={station.session} /> : <IdleDetail station={station} />}
      </div>
    </>
  )
}

function Header({ station: s, onClose }: { station: Station; onClose: () => void }) {
  const open = useMonitorUi((st) => st.open)
  const d = s.device
  const pc = isPcStation(s)
  const noun = deviceNoun(stationKind(s))
  const command = usePcCommand({ id: d?.id ?? '', name: d?.name ?? s.name })
  return (
    <div className="flex items-start gap-2 px-[22px] pt-[22px] pb-4">
      <div className="min-w-0 flex-1">
        <div className="flex items-center gap-2.5">
          <RD.Title className="truncate text-[22px] font-extrabold">{s.name}</RD.Title>
          <ConsoleChip type={s.console_type} dark />
        </div>
        <div className="mt-1.5 flex flex-wrap items-center gap-2">
          <StatusPill status={s.status} />
          {d ? (
            <Pill tone={d.online ? 'success' : 'danger'} icon={pc ? <Monitor /> : <Tv />}>
              {d.name} {d.online ? 'online' : 'offline'}
            </Pill>
          ) : (
            <Pill icon={<Unlink />}>Belum ada {noun}</Pill>
          )}
        </div>
      </div>
      {d ? (
        <Menu
          trigger={
            <button className="rounded-lg p-2 text-sub hover:bg-surface-alt" aria-label={`Aksi ${noun}`}>
              <MoreVertical className="size-5" />
            </button>
          }
          items={[
            { label: d.online ? `Kirim pesan ke ${noun}` : `Kirim pesan ke ${noun} (${noun} offline)`, icon: <MessageSquare />, disabled: !d.online, onSelect: () => open('message', s.id) },
            { label: `Kenali ${noun} (kedipkan layar)`, icon: <ScanEye />, disabled: !d.online, onSelect: () => void sessionActions.identify(d.id) },
            pc && { label: 'Kunci layar PC', icon: <Lock />, disabled: !d.online, onSelect: () => void command('lock') },
            pc && { label: 'Restart PC', icon: <RotateCcw />, disabled: !d.online, onSelect: () => void command('restart') },
            pc && { label: 'Matikan PC', icon: <Power />, danger: true, disabled: !d.online, onSelect: () => void command('shutdown') },
          ]}
        />
      ) : null}
      <button onClick={onClose} className="rounded-lg p-2 text-sub hover:bg-surface-alt" aria-label="Tutup">
        <X className="size-5" />
      </button>
    </div>
  )
}

function IdleDetail({ station: s }: { station: Station }) {
  const open = useMonitorUi((st) => st.open)
  const packages = packagesFor(usePackages().data ?? [], s.console_type)
  const maintenance = s.status === 'maintenance'
  return (
    <div>
      <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} className="flex items-center gap-4 rounded-[20px] bg-gradient-to-br from-primary-dark to-primary-deep p-5 text-white">
        {isPcStation(s) ? <Monitor className="size-10 shrink-0" /> : <Gamepad2 className="size-10 shrink-0" />}
        <div className="min-w-0">
          <p className="text-[18px] font-extrabold">{maintenance ? 'Sedang perawatan' : isPcStation(s) ? 'Siap dipakai' : 'Siap dimainkan'}</p>
          <p className="text-white/90">
            {s.rate_plan_name} · {Fmt.rupiah(s.price_per_hour)}/jam
          </p>
          {hasSpecialRate(s) ? <p className="mt-1 text-[12.5px] font-bold text-white/90">{s.active_rate_name} · normal {Fmt.rupiah(s.base_price_per_hour)}/jam</p> : null}
        </div>
      </motion.div>
      <Button size="lg" className="mt-4 w-full" disabled={maintenance} onClick={() => open('start', s.id)}>
        <Play /> Mulai Sesi
      </Button>
      {s.iot_enabled ? (
        <div className="mt-3 flex gap-2">
          <Button variant="outline" className="flex-1 text-success" onClick={() => void sessionActions.power(s, 'on')}>
            <Power /> Nyalakan Daya
          </Button>
          <Button variant="outline" className="flex-1 text-danger" onClick={() => void sessionActions.power(s, 'off')}>
            <Power /> Matikan Daya
          </Button>
        </div>
      ) : null}
      {s.next_booking ? (
        <div className="mt-4 rounded-xl bg-info-light px-3.5 py-2.5 text-[13px] font-bold text-info">
          Booking berikutnya {Fmt.time(s.next_booking.start_at)}–{Fmt.time(s.next_booking.end_at)} · {s.next_booking.customer_name}
        </div>
      ) : null}
      <p className="mt-5 mb-2.5 font-extrabold">Paket tersedia</p>
      {packages.length === 0 ? <p className="text-[13.5px] text-sub">Belum ada paket untuk {isPcStation(s) ? 'kelas PC' : 'konsol'} ini.</p> : null}
      {packages.map((p) => (
        <div key={p.id} className="mb-2 flex items-center gap-3.5 rounded-xl border border-line bg-white px-3.5 py-3">
          <div className="min-w-0 flex-1">
            <div className="flex items-center gap-1.5">
              <span className="truncate font-bold">{p.name}</span>
              {p.items && p.items.length > 0 ? <Pill tone="purple">Kombo</Pill> : null}
            </div>
            {p.items && p.items.length > 0 ? (
              <p className="truncate text-[11.5px] text-sub">+ {p.items.map((it) => `${it.qty}× ${it.product_name}`).join(', ')}</p>
            ) : null}
            {packageWindowLabel(p) ? <p className="text-[11.5px] font-semibold text-info">{packageWindowLabel(p)}</p> : null}
          </div>
          <span className="text-sub">{Fmt.minutes(p.duration_minutes)}</span>
          <span className="tabular font-extrabold text-primary-dark">{Fmt.rupiah(p.price)}</span>
        </div>
      ))}
      {s.note ? <p className="mt-3 text-sub">Catatan: {s.note}</p> : null}
    </div>
  )
}

function SessionDetail({ station: s, session }: { station: Station; session: Session }) {
  const open = useMonitorUi((st) => st.open)
  const busy = useMonitorUi((st) => !!st.busy[s.id])
  // Kunci menyertakan server_time: tiap potret sesi baru (WebSocket) memuat ulang linimasa.
  const detail = useQuery({
    queryKey: [...sessionKey(session.id), session.server_time],
    queryFn: () => api.get<Session>(`/sessions/${session.id}`),
    placeholderData: (prev) => prev,
  })
  const ended = session.status === 'ended'
  const pkg = isPackage(session)
  const prepaid = isPrepaid(session)
  const orders = session.orders ?? []
  return (
    <div>
      <TimerHero session={session} />
      <div className="mt-3.5 flex flex-wrap gap-2">
        {ended ? (
          <Button onClick={() => open('checkout', s.id)}>
            <Wallet /> Bayar {Fmt.rupiah(liveDue(session))}
          </Button>
        ) : null}
        {!ended && prepaid && (session.amount_due ?? 0) > 0 ? (
          <Button onClick={() => open('checkout', s.id)}>
            <Wallet /> Bayar kekurangan {Fmt.rupiah(session.amount_due ?? 0)}
          </Button>
        ) : null}
        {pkg ? (
          <Button variant="outline" onClick={() => open('extend', s.id)}>
            <TimerReset /> Tambah waktu
          </Button>
        ) : null}
        {session.status === 'running' ? (
          <Button variant="outline" disabled={busy} onClick={() => void sessionActions.pause(s)}>
            <Pause /> Jeda
          </Button>
        ) : null}
        {session.status === 'paused' ? (
          <Button variant="outline" className="text-success" disabled={busy} onClick={() => void sessionActions.resume(s)}>
            <Play /> Lanjut
          </Button>
        ) : null}
        {!ended ? (
          <Button variant="outline" className="text-danger" disabled={busy} onClick={() => void sessionActions.stop(s)}>
            <Square /> Stop
          </Button>
        ) : null}
        {!ended && !prepaid ? (
          <Button variant="outline" onClick={() => open('checkout', s.id)}>
            <Wallet /> Stop & bayar
          </Button>
        ) : null}
        <Button variant="outline" onClick={() => open('order', s.id)}>
          <Coffee /> Pesan F&B
        </Button>
        <Button variant="outline" onClick={() => open('move', s.id)}>
          <ArrowLeftRight /> Pindah
        </Button>
        <Button variant="ghost" className="text-danger hover:text-danger" disabled={busy} onClick={() => void sessionActions.cancel(s)}>
          <Trash2 /> Batalkan
        </Button>
      </div>

      <InfoGrid session={session} />

      <div className="mt-5 mb-2 flex items-center">
        <p className="flex-1 font-extrabold">Pesanan F&B</p>
        <span className="tabular font-extrabold">{Fmt.rupiah(session.fnb_amount)}</span>
      </div>
      {orders.length === 0 ? (
        <p className="text-[13.5px] text-sub">Belum ada pesanan.</p>
      ) : (
        <div className="space-y-1.5">
          <AnimatePresence initial={false}>
            {orders.map((o) => (
              <motion.div
                key={o.id}
                layout
                initial={{ opacity: 0, x: 12 }}
                animate={{ opacity: 1, x: 0 }}
                exit={{ opacity: 0, x: -12 }}
                className="flex items-center gap-2.5 rounded-xl border border-line bg-white py-1.5 pr-1 pl-3.5 text-[14px]"
              >
                <span className="font-extrabold text-primary-dark">{o.qty}×</span>
                <span className="min-w-0 flex-1 truncate font-semibold">
                  {o.product_name}
                  {o.is_combo ? <span className="ml-1.5 rounded bg-lilac px-1.5 py-0.5 text-[11px] font-bold text-purple">Kombo</span> : null}
                </span>
                <span className="tabular font-bold">{o.is_combo ? 'Termasuk' : Fmt.rupiah(o.subtotal)}</span>
                {o.paid ? <Pill tone="success">Lunas</Pill> : null}
                <button
                  hidden={o.paid}
                  className="rounded-lg p-1.5 text-muted hover:bg-danger-light hover:text-danger"
                  aria-label={`Hapus pesanan ${o.product_name}`}
                  title="Hapus pesanan"
                  onClick={() => void sessionActions.removeOrder(session, o.id, `${o.qty}× ${o.product_name}`)}
                >
                  <X className="size-4" />
                </button>
              </motion.div>
            ))}
          </AnimatePresence>
        </div>
      )}

      <p className="mt-6 mb-2.5 font-extrabold">Linimasa</p>
      {detail.isPending ? (
        <div className="py-3"><Spinner /></div>
      ) : detail.isError ? (
        <p className="text-[13px] font-semibold text-danger">{String(detail.error.message)}</p>
      ) : (
        <Timeline events={detail.data?.events ?? []} />
      )}
    </div>
  )
}

function TimerHero({ session }: { session: Session }) {
  const now = useNow()
  const pkg = isPackage(session)
  const ended = session.status === 'ended'
  const color = session.status === 'paused' ? 'var(--color-warning)' : ended ? 'var(--color-danger)' : 'var(--color-primary)'
  const timer = pkg ? (liveRemainingSeconds(session, now) ?? 0) : livePlayedSeconds(session, now)
  return (
    <div className="flex items-center gap-5 rounded-[20px] bg-gradient-to-br from-charcoal to-charcoal-deep p-5">
      <ProgressRing value={pkg ? 1 - sessionProgress(session, now) : 1} size={96} stroke={8} color={color} track="rgb(255 255 255 / 0.1)">
        <span className="text-white [&_svg]:size-7">{session.status === 'paused' ? <Pause /> : ended ? <AlarmClock /> : <Play />}</span>
      </ProgressRing>
      <div className="min-w-0">
        <p className="font-semibold text-white/70">{ended ? (pkg && timer > 0 ? 'Dihentikan · sisa paket' : 'Waktu habis') : pkg ? 'Sisa waktu' : 'Waktu main'}</p>
        <p className="tabular text-[34px] leading-tight font-extrabold text-white">{Fmt.clock(timer)}</p>
        <p className="mt-1 text-white/70">
          Tagihan <span className="tabular text-[16px] font-extrabold text-primary">{Fmt.rupiah(liveTotal(session, now))}</span>
          {isPrepaid(session) ? (
            <span className={cn('ml-2 text-[13px] font-bold', (session.amount_due ?? 0) > 0 ? 'text-warning' : 'text-mint')}>
              {(session.amount_due ?? 0) > 0 ? `· kurang ${Fmt.rupiah(session.amount_due ?? 0)}` : '· lunas dibayar di muka'}
            </span>
          ) : null}
        </p>
      </div>
    </div>
  )
}

function InfoGrid({ session }: { session: Session }) {
  const now = useNow(5000)
  const pkg = isPackage(session)
  const items: [string, string][] = [
    ['No. sesi', session.number],
    ['Mode', pkg ? `Paket · ${session.package_name}` : 'Argo'],
    ['Mulai', Fmt.dateTime(session.started_at)],
  ]
  if (pkg && session.status === 'running') items.push(['Perkiraan selesai', Fmt.time(new Date(now + (liveRemainingSeconds(session, now) ?? 0) * 1000))])
  if (session.status === 'paused') items.push(['Dijeda sejak', session.paused_at ? Fmt.time(session.paused_at) : '-'])
  if (session.ended_at) items.push(['Berhenti', Fmt.time(session.ended_at)])
  items.push(['Tarif', `${Fmt.rupiah(session.price_per_hour)}/jam`])
  if (session.active_rate_name) items.push(['Tarif berlaku', `${session.active_rate_name} · ${Fmt.rupiah(session.current_price_per_hour)}/jam`])
  if (pkg) items.push(['Total paket', Fmt.minutes(session.booked_minutes)])
  if (isPrepaid(session)) items.push(['Pembayaran', `Di muka · sudah dibayar ${Fmt.rupiah(session.paid_amount ?? 0)}`])
  items.push(['Pelanggan', session.customer_name || '-'])
  if (session.note) items.push(['Catatan', session.note])
  return (
    <div className="mt-5 rounded-2xl border border-line bg-white p-4">
      {items.map(([k, v]) => (
        <div key={k} className="flex gap-3 py-[5px] text-[13.5px]">
          <span className="w-[130px] shrink-0 text-sub">{k}</span>
          <span className="min-w-0 flex-1 font-bold break-words">{v}</span>
        </div>
      ))}
    </div>
  )
}

const EVENT_VISUAL: Record<string, { icon: ReactNode; color: string }> = {
  start: { icon: <Play />, color: 'var(--color-success)' },
  extend: { icon: <TimerReset />, color: 'var(--color-primary)' },
  pause: { icon: <Pause />, color: 'var(--color-warning)' },
  resume: { icon: <Play />, color: 'var(--color-success)' },
  stop: { icon: <Square />, color: 'var(--color-danger)' },
  timeup: { icon: <AlarmClock />, color: 'var(--color-danger)' },
  warning: { icon: <AlertTriangle />, color: 'var(--color-warning)' },
  move: { icon: <ArrowLeftRight />, color: 'var(--color-info)' },
  order: { icon: <Coffee />, color: 'var(--color-purple)' },
  order_removed: { icon: <X />, color: 'var(--color-muted)' },
  paid: { icon: <Wallet />, color: 'var(--color-success)' },
  prepaid: { icon: <Wallet />, color: 'var(--color-success)' },
  cancel: { icon: <Trash2 />, color: 'var(--color-danger)' },
  outage: { icon: <Zap />, color: 'var(--color-warning)' },
}

function Timeline({ events }: { events: SessionEvent[] }) {
  const list = [...events].reverse()
  if (list.length === 0) return <p className="text-[13.5px] text-sub">Belum ada kejadian.</p>
  return (
    <div>
      {list.map((e, i) => {
        const v = EVENT_VISUAL[e.type] ?? { icon: <Info />, color: 'var(--color-sub)' }
        return (
          <motion.div key={e.id} initial={{ opacity: 0, x: 10 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: Math.min(i, 12) * 0.04, duration: 0.22 }} className="flex gap-3">
            <div className="flex w-[30px] shrink-0 flex-col items-center">
              <span
                className="grid size-[30px] shrink-0 place-items-center rounded-full [&_svg]:size-[15px]"
                style={{ color: v.color, background: `color-mix(in srgb, ${v.color} 12%, transparent)` }}
              >
                {v.icon}
              </span>
              {i < list.length - 1 ? <span className="w-0.5 flex-1 bg-line" /> : null}
            </div>
            <div className={cn('min-w-0 flex-1 pt-1', i < list.length - 1 && 'pb-3.5')}>
              <p className="text-[13px] font-bold">{e.message}</p>
              <p className="text-[12px] text-sub">
                {Fmt.time(e.created_at)}
                {e.user_name ? ` · ${e.user_name}` : ''}
              </p>
            </div>
          </motion.div>
        )
      })}
    </div>
  )
}
