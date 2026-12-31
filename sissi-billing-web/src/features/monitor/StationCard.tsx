import { CalendarDays, Clock3, Gamepad2, Monitor, MoreHorizontal, Pause, Percent, Play, Plus, Power, Square, Tag, TimerReset, Tv, Unlink, Wallet, WifiOff, Wrench, Zap } from 'lucide-react'
import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { useSettings } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Tooltip } from '@/components/ui/misc'
import { useNow } from '@/hooks/useNow'
import { isPackage, isPrepaid, liveDue, livePlayedSeconds, liveRemainingSeconds, liveTotal, sessionProgress } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { deviceNoun, isPcStation, stationKind } from '@/lib/stationKind'
import { cn } from '@/lib/utils'
import type { RentalPackage, Session, Station } from '@/types/api'
import { sessionActions } from './actions'
import { bookingSoon, hasSpecialRate, statusColor } from './helpers'
import { ActBtn, ConsoleChip, ProgressRing, StatusPill } from './parts'
import { useMonitorUi } from './store'

const fnbCount = (s: Session) => (s.orders ?? []).reduce((a, o) => a + o.qty, 0)

/** Status hitung mundur saat ini (dipakai kartu & baris ringkas). */
function useLive(session: Session, warnSeconds: number) {
  const now = useNow()
  const remaining = liveRemainingSeconds(session, now)
  const low = session.status === 'running' && remaining != null && remaining <= warnSeconds
  const color =
    session.status === 'paused' ? 'var(--color-warning)' : session.status === 'ended' || low ? 'var(--color-danger)' : 'var(--color-success)'
  const textColor = session.status === 'paused' ? 'var(--color-warning-dark)' : color
  const pkg = isPackage(session)
  return {
    now,
    remaining,
    low,
    color,
    textColor,
    pkg,
    timer: pkg ? (remaining ?? 0) : livePlayedSeconds(session, now),
    ringValue: pkg ? 1 - sessionProgress(session, now) : 1,
    total: liveTotal(session, now),
  }
}

function deviceTip(s: Station) {
  const d = s.device
  if (!d) return `Belum ada ${deviceNoun(stationKind(s))} yang dipasangkan`
  if (d.online) return `${d.name} online`
  return `${d.name} offline${d.last_seen_at ? ` · terakhir ${Fmt.ago(d.last_seen_at)}` : ''}`
}

function DeviceBadge({ station }: { station: Station }) {
  const d = station.device
  return (
    <Tooltip content={deviceTip(station)}>
      <span
        className={cn(
          'grid size-8 shrink-0 place-items-center rounded-[10px] [&_svg]:size-[17px]',
          !d ? 'bg-surface-alt text-muted' : d.online ? 'bg-success-light text-success' : 'bg-danger-light text-danger',
        )}
      >
        {!d ? <Unlink /> : !d.online ? <WifiOff /> : isPcStation(station) ? <Monitor /> : <Tv />}
      </span>
    </Tooltip>
  )
}

/** Status stasiun kosong: "Siap dimainkan" hanya bila TV-nya tersambung. */
function idleState(s: Station): 'maintenance' | 'no-tv' | 'offline' | 'ready' {
  if (s.status === 'maintenance') return 'maintenance'
  if (!s.device) return 'no-tv'
  return s.device.online ? 'ready' : 'offline'
}

const idleLabel = (s: Station, state: ReturnType<typeof idleState>) => {
  const noun = deviceNoun(stationKind(s))
  return { maintenance: 'Sedang perawatan', 'no-tv': `Belum ada ${noun}`, offline: `${noun} offline`, ready: isPcStation(s) ? 'Siap dipakai' : 'Siap dimainkan' }[state]
}

/**
 * Nama stasiun = tombol pembuka panel detail untuk keyboard & pembaca layar.
 * Kartunya sendiri hanya bisa diklik, bukan `role="button"`, karena berisi
 * tombol lain. Tombol asli juga mencegah Enter ikut menekan tombol Tutup saat
 * fokus pindah ke panel.
 */
function StationName({ station: s, className }: { station: Station; className?: string }) {
  const openDetail = useMonitorUi((st) => st.openDetail)
  return (
    <button
      type="button"
      aria-haspopup="dialog"
      onClick={(e) => {
        e.stopPropagation()
        openDetail(s.id)
      }}
      className={cn('block max-w-full cursor-pointer truncate rounded-md text-left font-extrabold', className)}
    >
      {s.name}
    </button>
  )
}

// ── Kartu ───────────────────────────────────────────────────────────────────

export function StationCard({ station: s, warnSeconds, quickPackages }: { station: Station; warnSeconds: number; quickPackages: RentalPackage[] }) {
  const v = statusColor[s.status]
  const ended = s.status === 'ended'
  const openDetail = useMonitorUi((st) => st.openDetail)
  return (
    <motion.div
      onClick={() => openDetail(s.id)}
      whileHover={{ y: -3 }}
      transition={{ duration: 0.18 }}
      className={cn(
        'group flex cursor-pointer flex-col rounded-[var(--radius-card)] border bg-white shadow-[var(--shadow-card)] transition-[box-shadow,border-color] hover:shadow-[0_18px_36px_-18px_rgb(41_46_49/0.32)]',
        ended ? 'border-[1.6px]' : 'border-line',
      )}
      style={ended ? { borderColor: 'color-mix(in srgb, var(--color-danger) 55%, transparent)' } : undefined}
    >
      <div className="flex items-center gap-2.5 rounded-t-[var(--radius-card)] px-4 pt-3.5 pb-3" style={{ background: `linear-gradient(to bottom, ${v.soft}, transparent)` }}>
        <div
          className="grid size-[42px] shrink-0 place-items-center rounded-xl border bg-white text-[12px] font-black"
          style={{ color: v.text, borderColor: `color-mix(in srgb, ${v.color} 25%, transparent)` }}
        >
          {s.code.slice(0, 4)}
        </div>
        <div className="min-w-0 flex-1">
          <StationName station={s} className="text-[16px] leading-tight" />
          <div className="mt-1 flex items-center gap-1.5">
            <ConsoleChip type={s.console_type} dark />
            <StatusPill status={s.status} className="min-w-0" />
          </div>
        </div>
        <DeviceBadge station={s} />
      </div>

      <div className="px-[18px] pt-1.5">{s.session ? <SessionBody session={s.session} warnSeconds={warnSeconds} /> : <IdleBody station={s} />}</div>

      <NextBooking station={s} />

      {s.iot_enabled ? (
        <div className="mx-3.5 mt-2 flex items-center gap-1.5 rounded-xl bg-surface-alt px-2.5 py-1.5" onClick={(e) => e.stopPropagation()}>
          <Zap className="size-3.5 shrink-0 text-primary" />
          <span className="truncate text-[11.5px] font-semibold text-sub">Daya IoT</span>
          <div className="ml-auto flex gap-1">
            <button
              type="button"
              onClick={() => void sessionActions.power(s, 'on')}
              className="inline-flex items-center gap-1 rounded-lg bg-success-light px-2 py-0.5 text-[11px] font-bold text-success hover:brightness-95"
              title="Nyalakan daya stasiun"
            >
              <Power className="size-3" /> Nyala
            </button>
            <button
              type="button"
              onClick={() => void sessionActions.power(s, 'off')}
              className="inline-flex items-center gap-1 rounded-lg bg-danger-light px-2 py-0.5 text-[11px] font-bold text-danger hover:brightness-95"
              title="Matikan daya stasiun"
            >
              <Power className="size-3" /> Mati
            </button>
          </div>
        </div>
      ) : null}

      <div className="mt-auto p-3.5">
        <StationActions station={s} quickPackages={quickPackages} />
      </div>
    </motion.div>
  )
}

function NextBooking({ station: s }: { station: Station }) {
  const now = useNow(30_000)
  const b = s.next_booking
  if (!b || !bookingSoon(s, now)) return null
  return (
    <div className="mx-3.5 mt-2.5 flex items-center gap-2 rounded-[10px] bg-info-light px-2.5 py-1.5 text-info">
      <CalendarDays className="size-[15px] shrink-0" />
      <span className="truncate text-[12.5px] font-bold">
        Booking {Fmt.time(b.start_at)} · {b.customer_name}
      </span>
    </div>
  )
}

function IdleBody({ station: s }: { station: Station }) {
  const state = idleState(s)
  const maintenance = state === 'maintenance'
  const muted = state !== 'ready'
  const special = hasSpecialRate(s)
  return (
    <div className="flex h-[196px] flex-col items-center justify-center">
      <motion.div
        className={cn(
          'grid size-[84px] place-items-center rounded-full border-[6px]',
          state === 'offline' ? 'border-danger-light bg-rose text-danger' : muted ? 'border-line bg-surface-alt text-muted' : 'border-primary-soft bg-primary-light text-primary',
        )}
        animate={muted ? undefined : { scale: [1, 1.05, 1] }}
        transition={{ duration: 3.2, repeat: Infinity, ease: 'easeInOut' }}
      >
        {maintenance ? <Wrench className="size-9" /> : state === 'no-tv' ? <Unlink className="size-9" /> : state === 'offline' ? <WifiOff className="size-9" /> : isPcStation(s) ? <Monitor className="size-9" /> : <Gamepad2 className="size-9" />}
      </motion.div>
      <p className={cn('mt-3.5 text-[15px] font-extrabold', state === 'offline' && 'text-danger', state === 'no-tv' && 'text-sub')}>{idleLabel(s, state)}</p>
      {state === 'no-tv' ? (
        <Link to="/perangkat" onClick={(e) => e.stopPropagation()} className="mt-1 text-[12.5px] font-bold text-primary-dark hover:underline">
          Pasangkan {deviceNoun(stationKind(s))} di Perangkat →
        </Link>
      ) : state === 'offline' ? (
        <p className="mt-1 text-[12.5px] text-sub">{isPcStation(s) ? 'Nyalakan PC & cek kabel LAN-nya' : 'Nyalakan TV & cek Wi-Fi-nya'}{s.device?.last_seen_at ? ` · terakhir ${Fmt.ago(s.device.last_seen_at)}` : ''}</p>
      ) : special ? (
        <motion.div className="mt-1 flex items-center gap-1.5" animate={{ scale: [1, 1.04, 1] }} transition={{ duration: 2.4, repeat: Infinity, ease: 'easeInOut' }}>
          <Pill tone="purple" icon={<Percent />}>{s.active_rate_name}</Pill>
          <span className="text-[12.5px] font-extrabold text-purple">{Fmt.rupiah(s.price_per_hour)}/jam</span>
        </motion.div>
      ) : (
        <p className="mt-1 text-[12.5px] text-sub">
          {Fmt.rupiah(s.price_per_hour)}/jam · {s.rate_plan_name}
        </p>
      )}
    </div>
  )
}

function SessionBody({ session, warnSeconds }: { session: Session; warnSeconds: number }) {
  const live = useLive(session, warnSeconds)
  const ended = session.status === 'ended'
  const price = session.current_price_per_hour > 0 ? session.current_price_per_hour : session.price_per_hour
  const fnb = fnbCount(session)
  const right =
    live.pkg && session.status === 'running'
      ? `Selesai ${Fmt.time(new Date(live.now + (live.remaining ?? 0) * 1000))}`
      : live.pkg && session.status === 'paused'
        ? `Sisa ${Fmt.duration(live.remaining ?? 0)}`
        : null
  return (
    <div>
      <div className="relative mx-auto mt-1 grid size-[132px] place-items-center">
        {live.low || ended ? (
          <motion.div
            className="absolute inset-0 rounded-full"
            style={{ boxShadow: '0 0 26px 2px rgb(220 38 38 / 0.35)' }}
            animate={{ opacity: [0.2, 1, 0.2] }}
            transition={{ duration: 1.8, repeat: Infinity, ease: 'easeInOut' }}
          />
        ) : null}
        <ProgressRing value={live.ringValue} size={132} stroke={9} color={live.color} track={`color-mix(in srgb, ${live.color} ${live.pkg ? 12 : 18}%, transparent)`}>
          <span className={cn('tabular text-[22px] font-extrabold tracking-tight', ended ? 'text-danger' : 'text-ink')}>{Fmt.clock(live.timer)}</span>
          <span className="text-[11.5px] font-semibold text-sub">
            {ended ? (live.pkg && (live.remaining ?? 0) > 0 ? 'dihentikan' : 'waktu habis') : session.status === 'paused' ? 'dijeda' : live.pkg ? 'sisa waktu' : 'waktu main'}
          </span>
        </ProgressRing>
      </div>

      <div className="mt-3 space-y-1.5">
        <InfoRow
          icon={<Tag />}
          label={live.pkg ? session.package_name : `Argo ${Fmt.rupiah(price)}/jam${session.active_rate_name ? ` · ${session.active_rate_name}` : ''}`}
          value={session.customer_name || null}
          labelClass={!live.pkg && session.active_rate_name ? 'text-purple' : undefined}
        />
        <InfoRow icon={<Clock3 />} label={`Mulai ${Fmt.time(session.started_at)}`} value={right} />
      </div>

      <div className={cn('mt-2 flex items-center gap-1.5 rounded-xl px-3 py-2', live.low ? 'bg-danger-light' : 'bg-surface-alt')}>
        <span className="text-[12.5px] font-semibold text-sub">Tagihan</span>
        {fnb > 0 ? <Pill tone="purple">{fnb} F&B</Pill> : null}
        {isPrepaid(session) ? <PaidPill session={session} /> : null}
        <span className="tabular ml-auto text-[15px] font-extrabold">{Fmt.rupiah(live.total)}</span>
      </div>
    </div>
  )
}

/** Sesi bayar di muka: lunas, atau masih ada kekurangan. */
export function PaidPill({ session }: { session: Session }) {
  const due = session.amount_due ?? 0
  return due > 0 ? <Pill tone="warning">Kurang {Fmt.rupiahCompact(due)}</Pill> : <Pill tone="success">Lunas</Pill>
}

function InfoRow({ icon, label, value, labelClass }: { icon: ReactNode; label: string; value: string | null; labelClass?: string }) {
  return (
    <div className="flex items-center gap-1.5 text-[12.5px]">
      <span className="text-muted [&_svg]:size-3.5">{icon}</span>
      <span className={cn('min-w-0 flex-1 truncate font-semibold', labelClass)}>{label}</span>
      {value ? <span className="max-w-[50%] truncate text-sub">{value}</span> : null}
    </div>
  )
}

// ── Aksi (dipakai kartu & baris ringkas) ────────────────────────────────────

export function StationActions({ station: s, quickPackages }: { station: Station; quickPackages: RentalPackage[] }) {
  const open = useMonitorUi((st) => st.open)
  const busy = useMonitorUi((st) => !!st.busy[s.id])
  const prepay = !!useSettings().data?.prepay_packages
  const session = s.session

  if (!session) {
    const maintenance = s.status === 'maintenance'
    if (!maintenance && quickPackages.length > 0) {
      return (
        <div className="flex gap-2">
          {quickPackages.map((p, i) => (
            <ActBtn
              key={p.id}
              className="flex-1"
              primary={i === 0}
              icon={<Play />}
              label={Fmt.minutes(p.duration_minutes)}
              tooltip={prepay ? `Bayar dulu ${p.name} · ${Fmt.rupiah(p.price)}` : `Mulai ${p.name} · ${Fmt.rupiah(p.price)}`}
              disabled={busy}
              onClick={() => (prepay ? open('prepay', s.id, p.id) : void sessionActions.start(s, { mode: 'package', packageId: p.id }))}
            />
          ))}
          <ActBtn icon={<MoreHorizontal />} tooltip="Paket lain, argo, atau durasi bebas" onClick={() => open('start', s.id)} />
        </div>
      )
    }
    return <ActBtn className="w-full" primary icon={<Play />} label="Mulai Sesi" onClick={maintenance ? undefined : () => open('start', s.id)} />
  }

  if (session.status === 'ended') {
    return (
      <div className="flex gap-2">
        {isPackage(session) ? <ActBtn icon={<TimerReset />} tooltip="Tambah waktu" onClick={() => open('extend', s.id)} /> : null}
        <ActBtn className="flex-1" primary shimmer icon={<Wallet />} label={`Bayar ${Fmt.rupiah(liveDue(session))}`} onClick={() => open('checkout', s.id)} />
      </div>
    )
  }

  return (
    <div className="flex gap-2">
      {isPackage(session) ? <ActBtn className="flex-1" icon={<Plus />} label="Waktu" onClick={() => open('extend', s.id)} /> : null}
      {session.status === 'paused' ? (
        <ActBtn className="flex-1" tone="success" icon={<Play />} label="Lanjut" disabled={busy} onClick={() => void sessionActions.resume(s)} />
      ) : (
        <ActBtn className="flex-1" icon={<Pause />} label="Jeda" disabled={busy} onClick={() => void sessionActions.pause(s)} />
      )}
      <ActBtn className="flex-1" tone="danger" icon={<Square />} label="Stop" disabled={busy} onClick={() => void sessionActions.stop(s)} />
    </div>
  )
}

// ── Baris ringkas (layar pendek 1366×768) ───────────────────────────────────

export function StationRow({ station: s, warnSeconds, quickPackages }: { station: Station; warnSeconds: number; quickPackages: RentalPackage[] }) {
  const v = statusColor[s.status]
  const session = s.session
  const openDetail = useMonitorUi((st) => st.openDetail)
  const special = hasSpecialRate(s)
  return (
    <div
      onClick={() => openDetail(s.id)}
      className={cn('flex h-14 cursor-pointer items-center overflow-hidden rounded-[14px] border bg-white transition-colors hover:bg-peach', s.status === 'ended' ? '' : 'border-line')}
      style={s.status === 'ended' ? { borderColor: 'color-mix(in srgb, var(--color-danger) 60%, transparent)' } : undefined}
    >
      <div className="h-full w-1.5 shrink-0" style={{ background: v.color }} />
      <div className="ml-3.5 w-[136px] shrink-0">
        <div className="flex items-center gap-1.5">
          <StationName station={s} className="text-[15px]" />
          <Tooltip content={deviceTip(s)}>
            <span className={cn('size-2 shrink-0 rounded-full', !s.device ? 'bg-line-strong' : s.device.online ? 'bg-success' : 'bg-danger')} />
          </Tooltip>
        </div>
        <div className="mt-0.5">
          <ConsoleChip type={s.console_type} />
        </div>
      </div>
      <div className="w-[112px] shrink-0">
        <StatusPill status={s.status} />
      </div>
      <div className="w-[170px] shrink-0">
        {session ? (
          <RowTimer session={session} warnSeconds={warnSeconds} />
        ) : (
          <p className={cn('truncate text-[13.5px]', special ? 'font-bold text-purple' : 'text-sub')}>
            {special ? `${s.active_rate_name} · ` : ''}
            {Fmt.rupiah(s.price_per_hour)}/jam
          </p>
        )}
      </div>
      <div className="ml-4 min-w-0 flex-1">
        {session ? (
          <>
            <p className="truncate text-[13.5px] font-semibold">{[session.customer_name, isPackage(session) ? session.package_name : 'Argo'].filter(Boolean).join(' · ')}</p>
            {fnbCount(session) > 0 ? <p className="text-[12px] font-semibold text-purple">{fnbCount(session)} item F&B</p> : null}
          </>
        ) : (
          <p className={cn('truncate text-[13.5px] font-semibold', s.next_booking ? 'text-info' : 'text-ink')}>
            {s.next_booking ? `Booking ${Fmt.time(s.next_booking.start_at)} · ${s.next_booking.customer_name}` : idleLabel(s, idleState(s))}
          </p>
        )}
      </div>
      <div className="w-[96px] shrink-0 text-right">{session ? <RowTotal session={session} /> : null}</div>
      <div className="mr-2.5 ml-4 w-[272px] shrink-0">
        <StationActions station={s} quickPackages={quickPackages} />
      </div>
    </div>
  )
}

function RowTimer({ session, warnSeconds }: { session: Session; warnSeconds: number }) {
  const live = useLive(session, warnSeconds)
  return (
    <div>
      <p className="tabular text-[16px] font-extrabold" style={{ color: live.textColor }}>
        {session.status === 'ended' ? 'Waktu habis' : `${Fmt.clock(live.timer)}`}
        {session.status !== 'ended' ? <span className="ml-1.5 text-[11.5px] font-bold">{live.pkg ? 'sisa' : 'argo'}</span> : null}
      </p>
      <div className="mt-1 h-1 w-[150px] overflow-hidden rounded-full" style={{ background: `color-mix(in srgb, ${live.color} 12%, transparent)` }}>
        <div className="h-full rounded-full transition-[width] duration-1000 ease-linear" style={{ width: `${live.ringValue * 100}%`, background: live.color }} />
      </div>
    </div>
  )
}

function RowTotal({ session }: { session: Session }) {
  const now = useNow()
  return <span className="tabular text-[14px] font-extrabold">{Fmt.rupiah(liveTotal(session, now))}</span>
}
