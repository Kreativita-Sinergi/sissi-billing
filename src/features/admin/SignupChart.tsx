import { useId } from 'react'
import { Bar, BarChart, CartesianGrid, Cell, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { AXIS_TICK, GRID_STROKE, parseDay } from '@/features/dashboard/chartUtils'

const dayF = new Intl.DateTimeFormat('id-ID', { day: 'numeric', month: 'short' })
const longF = new Intl.DateTimeFormat('id-ID', { weekday: 'long', day: 'numeric', month: 'long' })

interface Point {
  date: string
  count: number
}

/** Pendaftar baru per hari (30 hari). Hari ini disorot oranye brand. */
export function SignupChart({ points, height = 220 }: { points: Point[]; height?: number }) {
  const gid = useId().replace(/:/g, '')
  const max = Math.max(4, ...points.map((p) => p.count))
  const top = Math.ceil(max * 1.15)
  const n = points.length
  const every = n > 16 ? Math.ceil(n / 7) : 1
  return (
    <div style={{ height }} role="img" aria-label={`Pendaftar 30 hari terakhir: ${points.reduce((a, p) => a + p.count, 0)} rental`}>
      <ResponsiveContainer width="100%" height="100%">
        <BarChart data={points} margin={{ top: 6, right: 18, bottom: 0, left: -18 }}>
          <defs>
            <linearGradient id={`su-hi-${gid}`} x1="0" y1="1" x2="0" y2="0">
              <stop offset="0%" stopColor="#E85A1C" />
              <stop offset="100%" stopColor="#F58A3D" />
            </linearGradient>
          </defs>
          <CartesianGrid vertical={false} stroke={GRID_STROKE} />
          <XAxis
            dataKey="date"
            tickLine={false}
            axisLine={false}
            tick={AXIS_TICK}
            interval={0}
            height={26}
            tickFormatter={(v: string, i: number) => ((n - 1 - i) % every === 0 ? dayF.format(parseDay(v)) : '')}
          />
          <YAxis domain={[0, top]} allowDecimals={false} tickLine={false} axisLine={false} tick={AXIS_TICK} width={40} />
          <Tooltip
            cursor={{ fill: 'rgb(241 112 44 / 0.06)', radius: 6 }}
            content={(p: { active?: boolean; payload?: readonly { payload?: unknown }[] }) => {
              const pt = p.active && p.payload?.length ? (p.payload[0].payload as Point) : null
              return pt ? (
                <div className="rounded-xl bg-charcoal px-3 py-2 text-white shadow-lg">
                  <p className="text-[11px] font-semibold text-white/70">{longF.format(parseDay(pt.date))}</p>
                  <p className="tabular text-[13.5px] font-extrabold">{pt.count} rental daftar</p>
                </div>
              ) : null
            }}
          />
          <Bar dataKey="count" barSize={n > 20 ? 9 : 16} radius={[5, 5, 0, 0]} background={{ fill: '#F3F1EE', radius: 5 }} animationDuration={600}>
            {points.map((_, i) => (
              <Cell key={i} fill={i === n - 1 ? `url(#su-hi-${gid})` : 'rgb(241 112 44 / 0.55)'} />
            ))}
          </Bar>
        </BarChart>
      </ResponsiveContainer>
    </div>
  )
}
