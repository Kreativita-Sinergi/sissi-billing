import { motion } from 'motion/react'
import { useStationAccess } from '@/hooks/useStationAccess'
import { MonitorPlay } from 'lucide-react'
import { useMemo } from 'react'
import { useNavigate } from 'react-router-dom'
import { useSettings } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { useNow } from '@/hooks/useNow'
import { isPackage, livePlayedSeconds, liveRemainingSeconds, liveTotal } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { statusLabel } from '@/lib/labels'
import { cn } from '@/lib/utils'
import { sortStations, useRealtime } from '@/store/realtime'
import type { Station, StationStatus } from '@/types/api'

const dot: Record<StationStatus, string> = {
  idle: 'bg-primary',
  running: 'bg-success',
  paused: 'bg-warning',
  ended: 'bg-danger',
  maintenance: 'bg-muted',
}

/** Status stasiun langsung dari realtime, yang paling mendesak di atas. */
export function LiveStations({ className }: { className?: string }) {
  const stations = useRealtime((s) => s.stations)
  const loaded = useRealtime((s) => s.loaded)
  const warn = (useSettings().data?.warn_before_minutes ?? 5) * 60
  const now = useNow()
  const navigate = useNavigate()
  const { allows } = useStationAccess()

  const list = useMemo(() => {
    const urgency = (s: Station) => {
      const ss = s.session
      if (!ss) return 1e8
      if (s.status === 'ended' || ss.status === 'ended') return -1
      return liveRemainingSeconds(ss, now) ?? 5e7
    }
    return sortStations(stations)
      .filter(allows)
      .map((s) => ({ s, u: urgency(s) }))
      .sort((a, b) => a.u - b.u)
      .slice(0, 7)
      .map((x) => x.s)
  }, [stations, now, allows])

  return (
    <SectionCard
      className={className}
      title="Stasiun sekarang"
      subtitle="Yang paling mendesak di atas"
      icon={<MonitorPlay />}
      action={
        <Button size="sm" variant="ghost" className="text-primary-dark" onClick={() => navigate('/monitor')}>
          Semua
        </Button>
      }
    >
      {!loaded ? (
        <p className="py-6 text-center text-[13px] text-sub">Menyambung ke stasiun…</p>
      ) : list.length === 0 ? (
        <p className="py-6 text-center text-[13px] text-sub">Belum ada stasiun.</p>
      ) : (
        <div className="-mx-1.5 space-y-0.5">
          {list.map((s) => {
            const ss = s.session
            const ended = s.status === 'ended' || ss?.status === 'ended'
            const remaining = ss ? liveRemainingSeconds(ss, now) : null
            const text = !ss
              ? statusLabel[s.status]
              : ended
                ? `Waktu habis · ${Fmt.rupiah(liveTotal(ss, now))}`
                : `${s.status === 'paused' ? 'Dijeda · ' : ''}${isPackage(ss) ? `Sisa ${Fmt.clock(remaining ?? 0)}` : `Argo ${Fmt.clock(livePlayedSeconds(ss, now))}`}`
            const urgent = !!ss && (ended || (remaining ?? Infinity) <= warn)
            return (
              <motion.button
                layout
                transition={{ type: 'spring', stiffness: 500, damping: 40 }}
                key={s.id}
                onClick={() => navigate(`/monitor?station=${s.id}`)}
                className="flex w-full items-center gap-2.5 rounded-xl px-1.5 py-[7px] text-left transition-colors hover:bg-surface-alt"
              >
                <span className="relative grid size-2.5 shrink-0 place-items-center">
                  {s.status === 'running' ? <span className={cn('absolute inset-0 animate-ping rounded-full opacity-50', dot[s.status])} /> : null}
                  <span className={cn('relative size-2.5 rounded-full', dot[s.status])} />
                </span>
                <span className="w-[92px] shrink-0 truncate text-[13.5px] font-bold">{s.name}</span>
                <span className="shrink-0 rounded-md bg-charcoal px-1.5 py-0.5 text-[10.5px] font-extrabold tracking-wide text-white">{s.console_type}</span>
                <span className={cn('tabular min-w-0 flex-1 truncate text-right text-[13px] font-bold', !ss ? 'text-muted' : urgent ? 'text-danger' : 'text-ink')}>{text}</span>
              </motion.button>
            )
          })}
        </div>
      )}
    </SectionCard>
  )
}
