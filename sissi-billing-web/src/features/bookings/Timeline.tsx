import { Plus } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useRef, useState } from 'react'
import { Card } from '@/components/ui/card'
import { Tooltip } from '@/components/ui/misc'
import { isPackage, liveRemainingSeconds } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { statusLabel } from '@/lib/labels'
import { cn } from '@/lib/utils'
import type { Booking, Station } from '@/types/api'
import { bookingStatusLabel, FIRST_HOUR, HEADER_HEIGHT, HOUR_WIDTH, HOURS, isActiveBooking, LABEL_WIDTH, ROW_HEIGHT, sameDay, TIMELINE_WIDTH, timelineOrigin, xOf } from './booking-utils'
import { ConsoleChip } from './controls'

const dotTone: Record<Station['status'], string> = {
  idle: 'bg-primary',
  running: 'bg-success',
  paused: 'bg-warning',
  ended: 'bg-danger',
  maintenance: 'bg-muted',
}

/**
 * Jadwal harian per stasiun: blok booking, sesi yang sedang berjalan, dan garis
 * "sekarang". Klik slot kosong untuk memesan setengah jam itu.
 */
export function Timeline({
  date,
  stations,
  bookings,
  ready,
  now,
  onSlot,
  onOpen,
}: {
  date: Date
  stations: Station[]
  bookings: Booking[]
  ready: boolean
  now: number
  onSlot: (stationId: string, start: Date) => void
  onOpen: (b: Booking) => void
}) {
  const origin = timelineOrigin(date)
  const scrollRef = useRef<HTMLDivElement>(null)
  const focusedFor = useRef<string | null>(null)
  const isToday = sameDay(date, new Date(now))
  const dayKey = Fmt.isoDate(date)
  const firstActive = bookings.find(isActiveBooking)?.start_at ?? null

  // Hari ini: mulai satu jam sebelum sekarang. Hari lain: booking pertama.
  useEffect(() => {
    const el = scrollRef.current
    if (!el || !ready || focusedFor.current === dayKey) return
    const smooth = focusedFor.current !== null
    focusedFor.current = dayKey
    const target = isToday ? now : firstActive ? Date.parse(firstActive) : null
    const left = target == null ? 0 : Math.max(0, xOf(timelineOrigin(date), target - 3600_000))
    el.scrollTo({ left, behavior: smooth ? 'smooth' : 'auto' })
  }, [dayKey, ready, isToday, now, firstActive, date])

  const nowX = xOf(origin, now)
  const showNow = nowX >= 0 && nowX <= TIMELINE_WIDTH
  const height = HEADER_HEIGHT + stations.length * ROW_HEIGHT

  return (
    <Card className="overflow-hidden p-0">
      <div className="flex">
        <div className="shrink-0 border-r border-line bg-white" style={{ width: LABEL_WIDTH }}>
          <div className="flex items-center px-4 text-[11px] font-extrabold tracking-[0.08em] text-muted uppercase" style={{ height: HEADER_HEIGHT }}>
            Stasiun
          </div>
          {stations.map((s) => (
            <div key={s.id} className="flex items-center gap-2 border-t border-line px-4" style={{ height: ROW_HEIGHT }}>
              <Tooltip content={statusLabel[s.status]}>
                <span className={cn('size-2 shrink-0 rounded-full', dotTone[s.status], (s.status === 'running' || s.status === 'ended') && 'animate-pulse-soft')} />
              </Tooltip>
              <span className="min-w-0 flex-1 truncate text-[13.5px] font-extrabold" title={s.name}>{s.name}</span>
              <ConsoleChip type={s.console_type} />
            </div>
          ))}
        </div>

        <div ref={scrollRef} className="thin-scroll min-w-0 flex-1 overflow-x-auto overflow-y-hidden">
          <div className="relative" style={{ width: TIMELINE_WIDTH, height }}>
            {/* Waktu yang sudah lewat diredupkan. */}
            {nowX > 0 ? <div className="pointer-events-none absolute top-0 bottom-0 left-0 bg-surface-alt/60" style={{ width: Math.min(nowX, TIMELINE_WIDTH) }} /> : null}

            {Array.from({ length: HOURS + 1 }, (_, h) => (
              <div key={h}>
                {h > 0 ? <div className="pointer-events-none absolute top-0 bottom-0 w-px bg-line" style={{ left: h * HOUR_WIDTH }} /> : null}
                {h < HOURS ? <div className="pointer-events-none absolute top-0 bottom-0 w-px border-l border-dashed border-line/70" style={{ left: h * HOUR_WIDTH + HOUR_WIDTH / 2 }} /> : null}
                {h < HOURS ? (
                  <span className={cn('tabular pointer-events-none absolute top-3 text-[12px] font-bold', (FIRST_HOUR + h) % 24 < FIRST_HOUR ? 'text-muted' : 'text-sub')} style={{ left: h * HOUR_WIDTH + 6 }}>
                    {String((FIRST_HOUR + h) % 24).padStart(2, '0')}:00
                  </span>
                ) : null}
              </div>
            ))}

            {/* Booking batal / tidak datang di bawah baris slot: slotnya bisa dipesan lagi. */}
            {stations.map((s, i) =>
              bookings.filter((b) => b.station_id === s.id && (b.status === 'cancelled' || b.status === 'no_show')).map((b) => <BookingBlock key={b.id} booking={b} row={i} origin={origin} onOpen={onOpen} />),
            )}

            {stations.map((s, i) => (
              <SlotRow key={s.id} top={HEADER_HEIGHT + i * ROW_HEIGHT} origin={origin} now={now} onPick={(start) => onSlot(s.id, start)} />
            ))}

            {stations.map((s, i) => (s.session ? <SessionBlock key={`s-${s.id}`} station={s} row={i} origin={origin} now={now} /> : null))}

            {stations.map((s, i) =>
              bookings
                .filter((b) => b.station_id === s.id && b.status !== 'cancelled' && b.status !== 'no_show')
                // Booking yang sudah check-in dan sesinya masih jalan cukup tampil sebagai blok sesi.
                .filter((b) => !(b.status === 'checked_in' && b.session_id && b.session_id === s.session?.id))
                .map((b) => <BookingBlock key={b.id} booking={b} row={i} origin={origin} onOpen={onOpen} />),
            )}

            {showNow ? (
              <div className="pointer-events-none absolute bottom-0 z-20" style={{ left: nowX - 1, top: 28 }}>
                <div className="absolute -top-[5px] -left-[4px] size-[10px] rounded-full bg-danger ring-2 ring-white" />
                <div className="h-full w-[2px] bg-danger" />
              </div>
            ) : null}
            {showNow ? (
              <span className="tabular pointer-events-none absolute top-[7px] z-20 -translate-x-1/2 rounded-md bg-danger px-1.5 py-0.5 text-[11px] font-extrabold text-white" style={{ left: nowX }}>
                {Fmt.time(new Date(now))}
              </span>
            ) : null}
          </div>
        </div>
      </div>
    </Card>
  )
}

/** Baris latar per stasiun: sorot setengah jam di bawah kursor. */
function SlotRow({ top, origin, now, onPick }: { top: number; origin: Date; now: number; onPick: (start: Date) => void }) {
  const [hover, setHover] = useState<number | null>(null)
  const half = HOUR_WIDTH / 2
  const slotStart = (i: number) => new Date(origin.getTime() + i * 30 * 60000)
  const usable = (i: number) => slotStart(i).getTime() >= now - 30 * 60000
  return (
    <div
      className={cn('absolute right-0 left-0 border-t border-line', hover != null && usable(hover) ? 'cursor-pointer' : 'cursor-default')}
      style={{ top, height: ROW_HEIGHT }}
      onMouseMove={(e) => {
        const i = Math.floor((e.clientX - e.currentTarget.getBoundingClientRect().left) / half)
        if (i !== hover) setHover(i)
      }}
      onMouseLeave={() => setHover(null)}
      onClick={() => {
        if (hover != null && usable(hover)) onPick(slotStart(hover))
      }}
    >
      {hover != null && usable(hover) ? (
        <div className="pointer-events-none absolute top-1.5 bottom-1.5 grid place-items-center rounded-lg border border-dashed border-primary/50 bg-primary-light text-primary" style={{ left: hover * half + 2, width: half - 4 }}>
          <Plus className="size-3.5" />
          <span className="tabular -mt-2 text-[10px] font-extrabold">{Fmt.time(slotStart(hover))}</span>
        </div>
      ) : null}
    </div>
  )
}

function sessionLabel(name: string, status: Station['status']) {
  const state = status === 'paused' ? 'Dijeda' : status === 'ended' ? 'Waktu habis' : ''
  if (!name) return state || 'Sedang main'
  return state ? `${name} · ${state.toLowerCase()}` : name
}

function SessionBlock({ station, row, origin, now }: { station: Station; row: number; origin: Date; now: number }) {
  const s = station.session!
  const end = isPackage(s) ? now + (liveRemainingSeconds(s, now) ?? 0) * 1000 : now + 30 * 60000
  const left = Math.min(TIMELINE_WIDTH, Math.max(0, xOf(origin, s.started_at)))
  const right = Math.min(TIMELINE_WIDTH, Math.max(0, xOf(origin, end)))
  if (right - left < 4) return null
  return (
    <div
      className={cn(
        'pointer-events-none absolute z-[5] flex items-center overflow-clip rounded-[10px] border',
        s.status === 'ended' ? 'border-danger/40 bg-danger/10 text-danger' : s.status === 'paused' ? 'border-warning/50 bg-warning/15 text-warning-dark' : 'border-success/50 bg-success/15 text-success',
        !isPackage(s) && 'border-r-0 [mask-image:linear-gradient(to_right,black_75%,transparent)]',
      )}
      style={{ left, width: right - left, top: HEADER_HEIGHT + row * ROW_HEIGHT + 8, height: ROW_HEIGHT - 16 }}
    >
      {/* Label menempel di tepi kiri layar gulir supaya tetap terbaca. */}
      <span className="sticky left-0 flex min-w-0 items-center gap-1.5 px-2">
        {s.status === 'running' ? <span className="size-1.5 shrink-0 animate-pulse-soft rounded-full bg-current" /> : null}
        <span className="truncate text-[12px] font-extrabold">
          {sessionLabel(s.customer_name, s.status)}
        </span>
      </span>
    </div>
  )
}

function BookingBlock({ booking: b, row, origin, onOpen }: { booking: Booking; row: number; origin: Date; onOpen: (b: Booking) => void }) {
  const rawLeft = xOf(origin, b.start_at)
  const rawRight = rawLeft + (b.duration_minutes * HOUR_WIDTH) / 60
  const left = Math.max(0, rawLeft)
  const right = Math.min(TIMELINE_WIDTH, rawRight)
  if (right - left < 2) return null
  const active = isActiveBooking(b)
  const struck = b.status === 'cancelled' || b.status === 'no_show'
  return (
    <motion.div
      initial={{ opacity: 0, scaleX: 0.9 }}
      animate={{ opacity: 1, scaleX: 1 }}
      transition={{ duration: 0.25 }}
      className={cn('absolute', active ? 'z-10' : b.status === 'checked_in' && 'z-[6]')}
      style={{ left, width: right - left, top: HEADER_HEIGHT + row * ROW_HEIGHT + 6, height: ROW_HEIGHT - 12, originX: 0 }}
    >
      <Tooltip content={`${b.customer_name} · ${Fmt.time(b.start_at)}–${Fmt.time(b.end_at)} · ${bookingStatusLabel[b.status]}`}>
        <button
          onClick={() => onOpen(b)}
          className={cn(
            'flex h-full w-full items-center overflow-clip rounded-[10px] text-left transition-transform hover:-translate-y-px',
            active && 'bg-gradient-to-r from-primary-dark to-primary-deep text-white shadow-[0_4px_10px_rgb(241_112_44/0.3)]',
            b.status === 'checked_in' && 'bg-success/15 text-success',
            struck && 'bg-muted/15 text-sub',
          )}
        >
          <span className="sticky left-0 flex min-w-0 flex-col px-2">
            <span className={cn('truncate text-[12.5px] font-extrabold leading-tight', struck && 'line-through')}>{b.customer_name}</span>
            <span className={cn('tabular truncate text-[11px] leading-tight', active ? 'text-white/90' : '')}>
              {Fmt.time(b.start_at)}–{Fmt.time(b.end_at)}
              {b.package_name ? ` · ${b.package_name}` : ''}
            </span>
          </span>
        </button>
      </Tooltip>
    </motion.div>
  )
}
