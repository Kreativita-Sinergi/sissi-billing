import { motion } from 'motion/react'
import { useId, useState, type ReactNode } from 'react'
import { Area, AreaChart, Bar, BarChart, CartesianGrid, Cell, Pie, PieChart, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { NamedValue, SeriesPoint } from '@/types/api'
import { AXIS_TICK, GRID_STROKE, chartColor, niceMax, quarterTicks } from './chartUtils'

// Grafik bersama Beranda & Laporan — padanan shared/widgets/charts.dart.

function TipBox({ title, value, caption }: { title: ReactNode; value: ReactNode; caption?: ReactNode }) {
  return (
    <div className="rounded-xl bg-charcoal px-3 py-2 text-white shadow-lg">
      <p className="text-[11px] font-semibold text-white/70">{title}</p>
      <p className="tabular text-[13.5px] font-extrabold">{value}</p>
      {caption ? <p className="text-[11px] text-white/70">{caption}</p> : null}
    </div>
  )
}

interface TipProps {
  active?: boolean
  payload?: readonly { payload?: unknown }[]
}

const pointOf = (p: TipProps) => (p.active && p.payload?.length ? (p.payload[0].payload as SeriesPoint) : null)

function EmptyChart({ height, label = 'Belum ada data' }: { height: number; label?: string }) {
  return (
    <div style={{ height }} className="grid place-items-center rounded-xl bg-surface-alt/60 text-[13px] font-semibold text-sub">
      {label}
    </div>
  )
}

/** Batang pendapatan per hari. Batang terakhir (hari ini) disorot gradasi brand. */
export function RevenueBarChart({ points, labelOf, height = 240, highlightLast = true }: { points: SeriesPoint[]; labelOf: (p: SeriesPoint) => string; height?: number; highlightLast?: boolean }) {
  const gid = useId().replace(/:/g, '')
  const max = niceMax(Math.max(0, ...points.map((p) => p.revenue)))
  const n = points.length
  const barSize = n > 20 ? 8 : n > 10 ? 14 : 24
  const every = n > 16 ? Math.floor(n / 8) : 1
  if (n === 0) return <EmptyChart height={height} />
  return (
    <div style={{ height }}>
      <ResponsiveContainer width="100%" height="100%">
        <BarChart data={points} margin={{ top: 6, right: 4, bottom: 0, left: 0 }}>
          <defs>
            <linearGradient id={`hi-${gid}`} x1="0" y1="1" x2="0" y2="0">
              <stop offset="0%" stopColor="#E85A1C" />
              <stop offset="100%" stopColor="#F58A3D" />
            </linearGradient>
            <linearGradient id={`lo-${gid}`} x1="0" y1="1" x2="0" y2="0">
              <stop offset="0%" stopColor="#F1702C" stopOpacity={0.35} />
              <stop offset="100%" stopColor="#F1702C" stopOpacity={0.6} />
            </linearGradient>
          </defs>
          <CartesianGrid vertical={false} stroke={GRID_STROKE} />
          <XAxis
            dataKey="label"
            tickLine={false}
            axisLine={false}
            tick={AXIS_TICK}
            interval={0}
            tickFormatter={(_, i) => (i % every === 0 ? labelOf(points[i]) : '')}
            height={26}
          />
          <YAxis domain={[0, max]} ticks={quarterTicks(max)} tickFormatter={(v: number) => Fmt.rupiahCompact(v)} tickLine={false} axisLine={false} tick={AXIS_TICK} width={64} />
          <Tooltip
            cursor={{ fill: 'rgb(241 112 44 / 0.06)', radius: 8 }}
            content={(p: TipProps) => {
              const pt = pointOf(p)
              return pt ? <TipBox title={labelOf(pt)} value={Fmt.rupiah(pt.revenue)} caption={`${pt.sessions} transaksi`} /> : null
            }}
          />
          <Bar dataKey="revenue" barSize={barSize} radius={[6, 6, 0, 0]} background={{ fill: '#F3F1EE', radius: 6 }} animationDuration={600}>
            {points.map((_, i) => (
              <Cell key={i} fill={highlightLast && i === n - 1 ? `url(#hi-${gid})` : `url(#lo-${gid})`} />
            ))}
          </Bar>
        </BarChart>
      </ResponsiveContainer>
    </div>
  )
}

/** Area per jam (00–23): pendapatan, atau jumlah transaksi bila `useSessions`. */
export function HourlyAreaChart({ points, height = 220, useSessions = false }: { points: SeriesPoint[]; height?: number; useSessions?: boolean }) {
  const gid = useId().replace(/:/g, '')
  // Jumlah transaksi: batas atas kelipatan 4 supaya keempat garis bantu bilangan bulat.
  const max = useSessions ? Math.max(4, Math.ceil((Math.max(0, ...points.map((p) => p.sessions)) * 1.25) / 4) * 4) : niceMax(Math.max(0, ...points.map((p) => p.revenue)))
  const ticks = quarterTicks(max)
  if (points.length === 0) return <EmptyChart height={height} />
  return (
    <div style={{ height }}>
      <ResponsiveContainer width="100%" height="100%">
        <AreaChart data={points} margin={{ top: 6, right: 8, bottom: 0, left: 0 }}>
          <defs>
            <linearGradient id={`area-${gid}`} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#F1702C" stopOpacity={0.26} />
              <stop offset="100%" stopColor="#F1702C" stopOpacity={0} />
            </linearGradient>
          </defs>
          <CartesianGrid vertical={false} stroke={GRID_STROKE} />
          <XAxis dataKey="label" tickLine={false} axisLine={false} tick={AXIS_TICK} ticks={points.filter((_, i) => i % 3 === 0).map((p) => p.label)} interval="equidistantPreserveStart" minTickGap={6} tickFormatter={(v: string) => `${v}:00`} height={26} />
          <YAxis
            domain={[0, max]}
            ticks={ticks}
            allowDecimals={false}
            tickFormatter={(v: number) => (useSessions ? String(v) : Fmt.rupiahCompact(v))}
            tickLine={false}
            axisLine={false}
            tick={AXIS_TICK}
            width={useSessions ? 32 : 64}
          />
          <Tooltip
            cursor={{ stroke: '#D9D3CC', strokeWidth: 1 }}
            content={(p: TipProps) => {
              const pt = pointOf(p)
              if (!pt) return null
              return useSessions ? (
                <TipBox title={`Jam ${pt.label}:00`} value={`${pt.sessions} transaksi`} caption={Fmt.rupiah(pt.revenue)} />
              ) : (
                <TipBox title={`Jam ${pt.label}:00`} value={Fmt.rupiah(pt.revenue)} caption={`${pt.sessions} transaksi`} />
              )
            }}
          />
          <Area
            type="monotone"
            dataKey={useSessions ? 'sessions' : 'revenue'}
            stroke="#F1702C"
            strokeWidth={2.5}
            strokeLinecap="round"
            fill={`url(#area-${gid})`}
            activeDot={{ r: 5, fill: '#F1702C', stroke: '#fff', strokeWidth: 2 }}
            animationDuration={600}
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  )
}

/** Donat + legenda untuk komposisi (konsol, metode bayar). */
export function DonutChart({ items, labelOf, size = 160, centerLabel = 'Total' }: { items: NamedValue[]; labelOf?: (name: string) => string; size?: number; centerLabel?: string }) {
  const [hover, setHover] = useState(-1)
  const total = items.reduce((a, e) => a + e.value, 0)
  if (total === 0) return <EmptyChart height={size} />
  const active = hover >= 0 ? items[hover] : null
  return (
    <div className="flex items-center gap-5">
      <div className="relative shrink-0" style={{ width: size, height: size }}>
        <PieChart width={size} height={size}>
          <Pie
            data={items}
            dataKey="value"
            nameKey="name"
            innerRadius={size * 0.32}
            outerRadius={size * 0.48}
            paddingAngle={items.length > 1 ? 2 : 0}
            cornerRadius={4}
            stroke="none"
            startAngle={90}
            endAngle={-270}
            animationDuration={500}
            onMouseEnter={(_, i) => setHover(i)}
            onMouseLeave={() => setHover(-1)}
          >
            {items.map((e, i) => (
              <Cell key={e.name} fill={chartColor(i)} fillOpacity={hover < 0 || hover === i ? 1 : 0.3} className="cursor-pointer outline-none transition-[fill-opacity]" />
            ))}
          </Pie>
        </PieChart>
        <div className="pointer-events-none absolute inset-0 grid place-items-center text-center">
          <div className="max-w-[60%]">
            <p className="truncate text-[11px] font-semibold text-sub">{active ? (labelOf?.(active.name) ?? active.name) : centerLabel}</p>
            <p className="tabular text-[14px] font-extrabold">{Fmt.rupiahCompact(active ? active.value : total)}</p>
          </div>
        </div>
      </div>
      <div className="min-w-0 flex-1 space-y-0.5">
        {items.map((e, i) => (
          <div
            key={e.name}
            onMouseEnter={() => setHover(i)}
            onMouseLeave={() => setHover(-1)}
            className={cn('flex items-center gap-2 rounded-lg px-1.5 py-1 transition-colors', hover === i && 'bg-surface-alt')}
          >
            <span className="size-2.5 shrink-0 rounded-[3px]" style={{ background: chartColor(i) }} />
            <span className={cn('min-w-0 flex-1 truncate text-[13px]', hover === i ? 'font-extrabold' : 'font-semibold')}>{labelOf?.(e.name) ?? e.name}</span>
            <span className="tabular text-[12.5px] text-sub">{Math.round((e.value * 100) / total)}%</span>
          </div>
        ))}
      </div>
    </div>
  )
}

/** Peringkat dengan batang horizontal beranimasi. Juara satu bergradasi brand. */
export function RankingBars({ items, valueLabel, captionOf, max = 8 }: { items: NamedValue[]; valueLabel: (e: NamedValue) => string; captionOf?: (e: NamedValue) => string; max?: number }) {
  if (items.length === 0) return <EmptyChart height={120} />
  const top = items.slice(0, max)
  const maxV = Math.max(1, ...top.map((e) => e.value))
  return (
    <div className="space-y-3">
      {top.map((e, i) => (
        <div key={e.name}>
          <div className="flex items-center gap-2.5">
            <span className={cn('grid size-[22px] shrink-0 place-items-center rounded-[7px] text-[11px] font-extrabold', i === 0 ? 'bg-primary-dark text-white' : 'bg-surface-alt text-sub')}>{i + 1}</span>
            <span className="min-w-0 flex-1 truncate text-[13px] font-bold">{e.name}</span>
            {captionOf ? <span className="tabular text-[12px] text-sub">{captionOf(e)}</span> : null}
            <span className="tabular text-[13px] font-extrabold">{valueLabel(e)}</span>
          </div>
          <div className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-surface-alt">
            <motion.div
              className={cn('h-full origin-left rounded-full', i === 0 ? 'bg-gradient-to-r from-[#F58A3D] to-[#E85A1C]' : 'bg-gradient-to-r from-charcoal/50 to-charcoal/75')}
              style={{ width: `${(e.value * 100) / maxV}%` }}
              initial={{ scaleX: 0 }}
              animate={{ scaleX: 1 }}
              transition={{ duration: 0.7, delay: i * 0.06, ease: [0.33, 1, 0.68, 1] }}
            />
          </div>
        </div>
      ))}
    </div>
  )
}
