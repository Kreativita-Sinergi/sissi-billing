import { ChevronRight, Gamepad2, LayoutGrid, PauseCircle, PlayCircle, RefreshCw, Rows3, Tv, Wallet, Banknote } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useMemo, useState, type ReactNode } from 'react'
import { useNavigate, useSearchParams } from 'react-router-dom'
import { packagesFor, usePackages, useSettings } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { PageHeader, Segmented } from '@/components/ui/misc'
import { EmptyState, LoadingState } from '@/components/ui/states'
import { useNow } from '@/hooks/useNow'
import { liveTotal } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import { isOccupied, sortStations, useRealtime } from '@/store/realtime'
import type { Station } from '@/types/api'
import { CheckoutDialog } from './Checkout'
import { COMPACT_BELOW, FILTERS, loadViewMode, matchesFilter, saveViewMode, useWindowHeight, type MonitorFilter, type ViewMode } from './helpers'
import { TickValue } from './parts'
import { ExtendSessionDialog, MoveSessionDialog, OrderDialog, SendMessageDialog, StartSessionDialog } from './SessionDialogs'
import { StationCard, StationRow } from './StationCard'
import { StationDetailSheet } from './StationDetail'
import { useMonitorUi } from './store'

export default function MonitorPage() {
  const stationsMap = useRealtime((s) => s.stations)
  const loaded = useRealtime((s) => s.loaded)
  const all = useMemo(() => sortStations(stationsMap), [stationsMap])
  const warnSeconds = (useSettings().data?.warn_before_minutes ?? 5) * 60
  const packages = usePackages().data
  const [filter, setFilter] = useState<MonitorFilter>('all')
  const [mode, setMode] = useState<ViewMode>(loadViewMode)
  const height = useWindowHeight()
  const compact = mode === 'list' || (mode === 'auto' && height < COMPACT_BELOW)
  const [refreshing, setRefreshing] = useState(false)
  // Panel & dialog tidak ikut terbuka lagi saat kembali ke halaman ini.
  useEffect(() => () => useMonitorUi.setState({ dialog: null, detailId: null }), [])
  // /monitor?station=<id> (mis. dari "Stasiun sekarang" di Beranda) membuka panel stasiunnya.
  const [params, setParams] = useSearchParams()
  const linked = params.get('station')
  useEffect(() => {
    if (!linked || !stationsMap[linked]) return
    useMonitorUi.getState().openDetail(linked)
    setParams({}, { replace: true })
  }, [linked, stationsMap, setParams])

  const stations = all.filter((s) => matchesFilter(s, filter))
  const quickFor = (s: Station) => packagesFor(packages ?? [], s.console_type).slice(0, 2)

  const setView = (v: 'cards' | 'list') => {
    setMode(v)
    saveViewMode(v)
  }
  const refresh = async () => {
    setRefreshing(true)
    await useRealtime.getState().refresh()
    setRefreshing(false)
  }

  const toolbar = (
    <>
      <Segmented<'cards' | 'list'>
        value={compact ? 'list' : 'cards'}
        onChange={setView}
        options={[
          { value: 'cards', label: 'Kartu', icon: <LayoutGrid /> },
          { value: 'list', label: 'Ringkas', icon: <Rows3 /> },
        ]}
      />
      <Button variant="outline" size={compact ? 'sm' : 'md'} className={compact ? 'h-9' : undefined} onClick={() => void refresh()}>
        <RefreshCw className={cn(refreshing && 'animate-spin')} /> Muat ulang
      </Button>
    </>
  )

  return (
    <div className={compact ? '-mt-2' : undefined}>
      {compact ? null : <PageHeader title="Monitor Stasiun" subtitle="Klik kartu untuk detail. Semua perubahan tersinkron real-time dengan TV." actions={toolbar} />}

      <SummaryStrip stations={all} compact={compact} />

      <div className={cn('flex flex-wrap items-center gap-2', compact ? 'my-3' : 'my-[18px]')}>
        {FILTERS.map((f) => {
          const n = all.filter((s) => matchesFilter(s, f.value)).length
          const on = filter === f.value
          return (
            <button
              key={f.value}
              type="button"
              onClick={() => setFilter(f.value)}
              className={cn(
                'inline-flex items-center gap-2 rounded-full border py-1.5 pr-1.5 pl-3.5 text-[13px] font-bold transition-all',
                on ? 'border-charcoal bg-charcoal text-white' : 'border-line-strong bg-white text-ink hover:border-primary hover:text-primary-dark',
              )}
            >
              {f.label}
              <span className={cn('tabular grid h-5 min-w-5 place-items-center rounded-full px-1.5 text-[11.5px] font-extrabold', on ? 'bg-white/15 text-white' : f.value === 'ended' && n > 0 ? 'bg-danger text-white' : 'bg-surface-alt text-sub')}>
                {n}
              </span>
            </button>
          )
        })}
        {compact ? <div className="ml-auto flex items-center gap-2">{toolbar}</div> : null}
      </div>

      {!loaded ? (
        <LoadingState label="Memuat stasiun…" className="h-80" />
      ) : all.length === 0 ? (
        <NoStations />
      ) : stations.length === 0 ? (
        <EmptyState icon={<Tv />} title="Tidak ada stasiun di filter ini" />
      ) : compact ? (
        <div className="space-y-1.5">
          {stations.map((s, i) => (
            <motion.div key={s.id} initial={{ opacity: 0, x: 12 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: i * 0.025, duration: 0.22, ease: [0.22, 1, 0.36, 1] }}>
              <StationRow station={s} warnSeconds={warnSeconds} quickPackages={quickFor(s)} />
            </motion.div>
          ))}
        </div>
      ) : (
        <div className="grid grid-cols-[repeat(auto-fill,minmax(268px,1fr))] gap-4">
          {stations.map((s, i) => (
            <motion.div key={s.id} className="flex" initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: i * 0.035, duration: 0.28, ease: [0.22, 1, 0.36, 1] }}>
              <div className="flex w-full [&>*]:w-full">
                <StationCard station={s} warnSeconds={warnSeconds} quickPackages={quickFor(s)} />
              </div>
            </motion.div>
          ))}
        </div>
      )}

      <StationDetailSheet />
      <DialogHost />
    </div>
  )
}

function NoStations() {
  const navigate = useNavigate()
  const isOwner = useIsOwner()
  return (
    <div className="rounded-[var(--radius-card)] border border-dashed border-line-strong bg-white">
      <EmptyState
        icon={<Gamepad2 />}
        title="Belum ada stasiun"
        message={
          isOwner
            ? 'Tambahkan stasiun pertama (satu TV & konsol) di Stasiun & Tarif. Tarif dan paket awal sudah siap dipakai, lalu pasangkan TV-nya di Perangkat TV.'
            : 'Minta pemilik rental menambahkan stasiun di menu Stasiun & Tarif.'
        }
        action={
          <Button onClick={() => navigate('/stasiun')}>
            {isOwner ? 'Tambah stasiun' : 'Buka Stasiun & Tarif'} <ChevronRight />
          </Button>
        }
      />
    </div>
  )
}

function SummaryStrip({ stations, compact }: { stations: Station[]; compact: boolean }) {
  const running = stations.filter((s) => s.status === 'running').length
  const paused = stations.filter((s) => s.status === 'paused').length
  const ended = stations.filter((s) => s.status === 'ended').length
  const usable = stations.filter((s) => s.status !== 'maintenance').length
  const busy = stations.filter(isOccupied).length
  const devices = stations.filter((s) => s.device != null)
  const online = devices.filter((s) => s.device?.online).length
  return (
    <div className={cn('grid gap-3', compact ? 'grid-cols-[repeat(auto-fill,minmax(140px,1fr))]' : 'grid-cols-[repeat(auto-fill,minmax(168px,1fr))]')}>
      <MiniStat label="Terpakai" value={`${busy} / ${usable}`} icon={<Gamepad2 />} color="var(--color-primary)" progress={usable === 0 ? 0 : busy / usable} compact={compact} />
      <MiniStat label="Sedang main" value={String(running)} icon={<PlayCircle />} color="var(--color-success)" compact={compact} />
      <MiniStat label="Dijeda" value={String(paused)} icon={<PauseCircle />} color="var(--color-warning)" compact={compact} />
      <MiniStat label="Menunggu bayar" value={String(ended)} icon={<Wallet />} color="var(--color-danger)" compact={compact} />
      <RunningBill stations={stations} compact={compact} />
      <MiniStat
        label="TV online"
        value={`${online} / ${devices.length}`}
        icon={<Tv />}
        color={online === devices.length ? 'var(--color-success)' : 'var(--color-danger)'}
        compact={compact}
      />
    </div>
  )
}

function RunningBill({ stations, compact }: { stations: Station[]; compact: boolean }) {
  const now = useNow()
  const total = stations.reduce((a, s) => a + (s.session ? liveTotal(s.session, now) : 0), 0)
  return <MiniStat label="Tagihan berjalan" value={Fmt.rupiahCompact(total)} icon={<Banknote />} color="var(--color-purple)" compact={compact} />
}

function MiniStat({ label, value, icon, color, progress, compact }: { label: string; value: string; icon: ReactNode; color: string; progress?: number; compact: boolean }) {
  return (
    <div className={cn('flex items-center rounded-2xl border border-line bg-white', compact ? 'gap-2.5 px-3 py-2.5' : 'gap-3 p-3.5')}>
      <div
        className={cn('grid shrink-0 place-items-center rounded-xl [&_svg]:size-5', compact ? 'size-8' : 'size-9')}
        style={{ color, background: `color-mix(in srgb, ${color} 12%, transparent)` }}
      >
        {icon}
      </div>
      <div className="min-w-0 flex-1">
        <p className="truncate text-[12px] font-semibold text-sub">{label}</p>
        <TickValue value={value} className={cn('tabular font-extrabold leading-tight', compact ? 'text-[17px]' : 'text-[19px]')} />
        {progress != null ? (
          <div className="mt-1.5 h-[5px] overflow-hidden rounded-full" style={{ background: `color-mix(in srgb, ${color} 12%, transparent)` }}>
            <motion.div className="h-full rounded-full" style={{ background: color }} initial={{ width: 0 }} animate={{ width: `${Math.round(progress * 100)}%` }} transition={{ duration: 0.6, ease: 'easeOut' }} />
          </div>
        ) : null}
      </div>
    </div>
  )
}

function DialogHost() {
  const dialog = useMonitorUi((s) => s.dialog)
  const close = useMonitorUi((s) => s.close)
  const station = useRealtime((s) => (dialog ? s.stations[dialog.stationId] : undefined))
  if (!dialog || !station) return null
  const key = `${dialog.kind}:${dialog.stationId}`
  switch (dialog.kind) {
    case 'start':
      return <StartSessionDialog key={key} station={station} onClose={close} />
    case 'extend':
      return <ExtendSessionDialog key={key} station={station} onClose={close} />
    case 'order':
      return <OrderDialog key={key} station={station} onClose={close} />
    case 'message':
      return <SendMessageDialog key={key} station={station} onClose={close} />
    case 'move':
      return (
        <MoveSessionDialog
          key={key}
          station={station}
          onClose={close}
          onMoved={(t) => {
            close()
            const ui = useMonitorUi.getState()
            if (ui.detailId === station.id) ui.openDetail(t.id)
          }}
        />
      )
    case 'checkout':
      return (
        <CheckoutDialog
          key={key}
          station={station}
          onClose={close}
          onPaid={() => {
            const ui = useMonitorUi.getState()
            if (ui.detailId === station.id) ui.closeDetail()
          }}
        />
      )
  }
}
