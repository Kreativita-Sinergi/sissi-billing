import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query'
import {
  Activity,
  AlarmClock,
  BarChart3,
  CalendarDays,
  Clock3,
  Coffee,
  Gamepad2,
  Info,
  MonitorPlay,
  Pause,
  Play,
  ReceiptText,
  Timer,
  TimerReset,
  Tv,
  Wallet,
} from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, type ReactNode } from 'react'
import { useNavigate } from 'react-router-dom'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { PageHeader } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { useNow } from '@/hooks/useNow'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useAuth, useIsOwner } from '@/store/auth'
import { useRealtime } from '@/store/realtime'
import { BranchesCard } from '@/features/reports/BranchesCard'
import type { Booking, Dashboard, SessionEvent } from '@/types/api'
import { DonutChart, HourlyAreaChart, RankingBars, RevenueBarChart } from './charts'
import { parseDay } from './chartUtils'
import { KpiBar, KpiCard } from './KpiCard'
import { LiveStations } from './LiveStations'
import { OnboardingChecklist } from './OnboardingChecklist'

function greeting(hour: number) {
  if (hour < 11) return 'Selamat pagi'
  if (hour < 15) return 'Selamat siang'
  if (hour < 18) return 'Selamat sore'
  return 'Selamat malam'
}

const fade = (delay: number) => ({ initial: { opacity: 0, y: 8 }, animate: { opacity: 1, y: 0 }, transition: { delay, duration: 0.4 } })

export default function DashboardPage() {
  const user = useAuth((s) => s.user)
  const now = useNow(60_000)
  const navigate = useNavigate()
  const qc = useQueryClient()
  const dash = useQuery({
    queryKey: qk.dashboard,
    queryFn: () => api.get<Dashboard>('/dashboard'),
    // Cadangan bila event realtime terlewat.
    refetchInterval: 60_000,
    placeholderData: keepPreviousData,
  })

  // transaction.created sudah memuat ulang qk.dashboard; waktu habis juga
  // mengubah angka "menunggu pembayaran".
  useEffect(
    () =>
      useRealtime.getState().subscribe((e) => {
        if (e.type === 'session.timeup') void qc.invalidateQueries({ queryKey: qk.dashboard })
      }),
    [qc],
  )

  return (
    <div>
      <PageHeader
        title={`${greeting(new Date(now).getHours())}, ${user?.name ?? ''} 👋`}
        subtitle="Ini kondisi rental hari ini. Angka diperbarui otomatis."
        actions={
          <Button variant="outline" onClick={() => navigate('/monitor')}>
            <MonitorPlay /> Buka Monitor
          </Button>
        }
      />
      <OnboardingChecklist />
      {dash.isPending ? (
        <LoadingState label="Menyiapkan ringkasan…" className="h-[400px]" />
      ) : dash.isError && !dash.data ? (
        <ErrorState message={errorMessage(dash.error)} onRetry={() => void dash.refetch()} />
      ) : (
        <DashboardBody data={dash.data} />
      )}
    </div>
  )
}

function DashboardBody({ data }: { data: Dashboard }) {
  const owner = useIsOwner()
  const delta = data.revenue_yesterday === 0 ? null : ((data.revenue_today - data.revenue_yesterday) * 100) / data.revenue_yesterday
  const used = data.stations_busy + data.stations_ended
  const usable = data.stations_total || 1
  const allOnline = data.devices_online === data.devices_total
  const total7 = list(data.last_7_days).reduce((a, p) => a + p.revenue, 0)

  const kpis = [
    <KpiCard key={0} index={0}
      highlight
      label="Pendapatan hari ini"
      value={Fmt.rupiah(data.revenue_today)}
      icon={<Wallet />}
      caption={delta == null ? `Kemarin ${Fmt.rupiah(data.revenue_yesterday)}` : `${delta >= 0 ? '▲' : '▼'} ${Math.abs(delta).toFixed(0)}% dibanding kemarin`}
    />,
    <KpiCard key={1} index={1}
      label="Stasiun terpakai"
      value={`${used} / ${data.stations_total}`}
      icon={<Gamepad2 />}
      tone="success"
      caption={data.stations_ended > 0 ? `${data.stations_ended} menunggu pembayaran` : `Okupansi ${Math.round((used * 100) / usable)}%`}
      captionClass={data.stations_ended > 0 ? 'text-danger' : undefined}
      footer={<KpiBar value={used / usable} />}
    />,
    <KpiCard key={2} index={2} label="Total jam main" value={Fmt.hours(data.play_seconds_today)} icon={<Timer />} tone="info" caption={`${data.sessions_today} sesi dimulai hari ini`} />,
    <KpiCard key={3} index={3} label="Transaksi" value={Fmt.number(data.transactions_today)} icon={<ReceiptText />} tone="purple" caption={`Rata-rata ${Fmt.rupiah(data.avg_ticket_today)}`} />,
    <KpiCard key={4} index={4} label="Sewa vs F&B" value={Fmt.rupiahCompact(data.rental_today)} icon={<Coffee />} tone="teal" caption={`+ ${Fmt.rupiahCompact(data.fnb_today)} dari makanan & minuman`} />,
    <KpiCard key={5} index={5}
      label="TV online"
      value={`${data.devices_online} / ${data.devices_total}`}
      icon={<Tv />}
      tone={allOnline ? 'success' : 'danger'}
      caption={data.open_calls > 0 ? `${data.open_calls} panggilan belum ditangani` : 'Semua panggilan tertangani'}
      captionClass={data.open_calls > 0 ? 'text-primary-dark' : undefined}
    />,
  ]

  return (
    <div className="@container space-y-[18px]">
      <div className="grid grid-cols-1 gap-4 @2xl:grid-cols-2 @5xl:grid-cols-3">
        {kpis}
      </div>

      <motion.div {...fade(0.2)} className="grid grid-cols-1 gap-[18px] @5xl:grid-cols-5">
        <SectionCard className="@5xl:col-span-3" title="Pendapatan 7 hari" subtitle={`Total ${Fmt.rupiah(total7)}`} icon={<BarChart3 />}>
          <RevenueBarChart points={list(data.last_7_days)} labelOf={(p) => Fmt.dayShort(parseDay(p.label))} />
        </SectionCard>
        <LiveStations className="@5xl:col-span-2" />
      </motion.div>

      <motion.div {...fade(0.32)} className="grid grid-cols-1 gap-[18px] @2xl:grid-cols-2 @5xl:grid-cols-3">
        <SectionCard title="Jam ramai hari ini" subtitle="Pendapatan per jam" icon={<Clock3 />}>
          <HourlyAreaChart points={list(data.hourly_today)} height={200} />
        </SectionCard>
        <SectionCard title="Pendapatan per konsol" subtitle="Hari ini" icon={<Gamepad2 />}>
          <DonutChart items={list(data.console_usage)} size={150} />
        </SectionCard>
        <SectionCard title="F&B terlaris" subtitle="Hari ini" icon={<Coffee />}>
          <RankingBars items={list(data.top_products)} valueLabel={(e) => `${e.count}×`} captionOf={(e) => Fmt.rupiahCompact(e.value)} max={5} />
        </SectionCard>
      </motion.div>

      <motion.div {...fade(0.42)} className="grid grid-cols-1 items-start gap-[18px] @4xl:grid-cols-5">
        <SectionCard className="@4xl:col-span-3" title="Aktivitas terbaru" subtitle="Semua kejadian di stasiun" icon={<Activity />}>
          {list(data.recent_events).length === 0 ? (
            <p className="p-3 text-[13.5px] text-sub">Belum ada aktivitas.</p>
          ) : (
            <div>
              {list(data.recent_events)
                .slice(0, 10)
                .map((e, i) => (
                  <ActivityRow key={e.id} event={e} index={i} />
                ))}
            </div>
          )}
        </SectionCard>
        <UpcomingBookings className="@4xl:col-span-2" />
      </motion.div>

      {owner ? (
        <motion.div {...fade(0.48)}>
          <BranchesCard />
        </motion.div>
      ) : null}
    </div>
  )
}

const eventVisual: Record<string, { icon: ReactNode; cls: string }> = {
  start: { icon: <Play />, cls: 'bg-success-light text-success' },
  paid: { icon: <Wallet />, cls: 'bg-peach text-primary' },
  timeup: { icon: <AlarmClock />, cls: 'bg-danger-light text-danger' },
  extend: { icon: <TimerReset />, cls: 'bg-info-light text-info' },
  order: { icon: <Coffee />, cls: 'bg-lilac text-purple' },
  pause: { icon: <Pause />, cls: 'bg-warning-light text-warning-dark' },
}

function ActivityRow({ event, index }: { event: SessionEvent; index: number }) {
  const v = eventVisual[event.type] ?? { icon: <Info />, cls: 'bg-surface-alt text-sub' }
  return (
    <motion.div
      initial={{ opacity: 0, x: 12 }}
      animate={{ opacity: 1, x: 0 }}
      transition={{ delay: 0.45 + index * 0.03 }}
      className="flex items-center gap-3 border-b border-line py-[9px] last:border-b-0"
    >
      <div className={cn('grid size-[34px] shrink-0 place-items-center rounded-[10px] [&_svg]:size-[17px]', v.cls)}>{v.icon}</div>
      <span className="w-[110px] shrink-0 truncate text-[13.5px] font-extrabold">{event.station_name}</span>
      <span className="min-w-0 flex-1 truncate text-[13.5px]">{event.message}</span>
      {event.user_name ? <span className="hidden shrink-0 text-[12.5px] text-sub @2xl:inline">{event.user_name}</span> : null}
      <span className="w-[90px] shrink-0 text-right text-[12.5px] text-muted">{Fmt.ago(event.created_at)}</span>
    </motion.div>
  )
}

function UpcomingBookings({ className }: { className?: string }) {
  const navigate = useNavigate()
  const now = useNow(60_000)
  const today = Fmt.isoDate(new Date(now))
  const tomorrow = Fmt.isoDate(new Date(new Date(now).setHours(24, 0, 0, 0)))
  const q = useQuery({
    queryKey: [...qk.bookings, 'today', today],
    queryFn: async () => list(await api.get<Booking[]>('/bookings', { from: today, to: tomorrow })),
  })
  const items = (q.data ?? []).filter((b) => b.status === 'booked' && Date.parse(b.end_at) > now).sort((a, b) => a.start_at.localeCompare(b.start_at))
  return (
    <SectionCard
      className={className}
      title="Booking hari ini"
      subtitle={items.length === 0 ? 'Belum ada yang memesan' : `${items.length} pemesan belum datang`}
      icon={<CalendarDays />}
      action={
        <Button size="sm" variant="ghost" className="text-primary-dark" onClick={() => navigate('/booking')}>
          Jadwal
        </Button>
      }
    >
      {items.length === 0 ? (
        <p className="py-3 text-[13.5px] text-sub">Tawarkan booking ke pelanggan yang ingin main di jam ramai.</p>
      ) : (
        <div className="space-y-0.5">
          {items.slice(0, 8).map((b) => (
            <div key={b.id} className="flex items-center gap-2.5 py-[7px]">
              <span className="tabular rounded-lg bg-primary-light px-2 py-1 text-[13px] font-extrabold text-primary-dark">{Fmt.time(b.start_at)}</span>
              <span className="min-w-0 flex-1 truncate text-[13.5px] font-bold">
                {b.customer_name} · {b.station_name}
              </span>
              <span className="shrink-0 text-[12.5px] text-sub">{Fmt.minutes(b.duration_minutes)}</span>
            </div>
          ))}
        </div>
      )}
    </SectionCard>
  )
}
