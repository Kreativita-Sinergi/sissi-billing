import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { BadgePercent, BarChart3, Clock3, Coffee, FileDown, Gamepad2, ReceiptText, Timer, Tv, UsersRound, Wallet, WalletCards } from 'lucide-react'
import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { PageHeader } from '@/components/ui/misc'
import { ErrorState, LoadingState, Spinner } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import type { Report } from '@/types/api'
import { DonutChart, HourlyAreaChart, RankingBars, RevenueBarChart } from '@/features/dashboard/charts'
import { KpiCard } from '@/features/dashboard/KpiCard'
import { BranchesCard } from './BranchesCard'
import { DateRangeBar } from './DateRangeBar'
import { MonthlyRecapCard } from './MonthlyRecapCard'
import { exportReportCsv, parseDay, useReportRange } from './range'

export default function ReportsPage() {
  const { from, to, set } = useReportRange()
  const q = useQuery({
    queryKey: [...qk.reports, from, to],
    queryFn: () => api.get<Report>('/reports', { from, to }),
    placeholderData: keepPreviousData,
  })

  const exportCsv = () => {
    if (!q.data) return
    exportReportCsv(q.data)
    toast.success('Laporan diekspor', `laporan_${q.data.from}_${q.data.to}.csv`)
  }

  return (
    <div>
      <PageHeader
        title="Laporan"
        subtitle="Pendapatan, jam ramai, performa stasiun, dan produk terlaris."
        actions={
          <Button variant="outline" disabled={!q.data} onClick={exportCsv}>
            <FileDown /> Ekspor CSV
          </Button>
        }
      />
      <div className="mb-[18px] flex items-center gap-3">
        <DateRangeBar from={from} to={to} onChange={set} />
        {q.isFetching && q.isPlaceholderData ? <Spinner className="size-4" /> : null}
      </div>
      {q.isPending ? (
        <LoadingState label="Menghitung laporan…" className="h-[400px]" />
      ) : q.isError && !q.data ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <motion.div animate={{ opacity: q.isPlaceholderData ? 0.6 : 1 }} transition={{ duration: 0.2 }}>
          <ReportBody report={q.data} />
        </motion.div>
      )}
      <div className="mt-[18px]">
        <MonthlyRecapCard onPickMonth={set} />
      </div>
    </div>
  )
}

const fade = (delay: number) => ({ initial: { opacity: 0, y: 8 }, animate: { opacity: 1, y: 0 }, transition: { delay, duration: 0.4 } })

function Pair({ children, delay }: { children: ReactNode; delay: number }) {
  return (
    <motion.div {...fade(delay)} className="grid grid-cols-1 gap-[18px] @3xl:grid-cols-2">
      {children}
    </motion.div>
  )
}

function ReportBody({ report: r }: { report: Report }) {
  const daily = list(r.daily)
  const days = daily.length
  const pct = (v: number) => (r.revenue === 0 ? undefined : `${Math.round((v * 100) / r.revenue)}% dari pendapatan`)
  const byConsole = list(r.by_console)

  return (
    <div className="@container space-y-[18px]">
      <div className="grid grid-cols-1 gap-4 @xl:grid-cols-2 @4xl:grid-cols-3 @5xl:grid-cols-4">
        <KpiCard index={0} highlight label="Total pendapatan" value={Fmt.rupiah(r.revenue)} icon={<Wallet />} caption={days > 1 ? `Rata-rata ${Fmt.rupiah(Math.floor(r.revenue / days))}/hari` : undefined} />
        <KpiCard index={1} label="Sewa" value={Fmt.rupiah(r.rental)} icon={<Gamepad2 />} tone="success" caption={pct(r.rental)} />
        <KpiCard index={2} label="F&B" value={Fmt.rupiah(r.fnb)} icon={<Coffee />} tone="teal" caption={pct(r.fnb)} />
        <KpiCard index={3} label="Transaksi" value={Fmt.number(r.transactions)} icon={<ReceiptText />} tone="purple" caption={`Rata-rata ${Fmt.rupiah(r.avg_ticket)}`} />
        <KpiCard index={4} label="Total jam main" value={Fmt.hours(r.play_seconds)} icon={<Timer />} tone="info" caption={`${Fmt.number(r.sessions)} sesi · rata-rata ${Fmt.duration(r.avg_session_seconds)}`} />
        <KpiCard index={5} label="Isi ulang saldo member" value={Fmt.rupiah(r.topups)} icon={<WalletCards />} caption={`${Fmt.rupiah(r.balance_used)} dipakai untuk bayar`} />
        <KpiCard
          index={6}
          label="Diskon & pembatalan"
          value={Fmt.rupiah(r.discount)}
          icon={<BadgePercent />}
          tone="warning"
          caption={`${r.voided} transaksi dibatalkan`}
          captionClass={r.voided > 0 ? 'text-danger' : undefined}
        />
      </div>

      <motion.div {...fade(0.15)}>
        <SectionCard title="Pendapatan harian" subtitle={`${Fmt.date(parseDay(r.from))} – ${Fmt.date(parseDay(r.to))}`} icon={<BarChart3 />}>
          <RevenueBarChart points={daily} height={280} highlightLast={false} labelOf={(p) => Fmt.dayShort(parseDay(p.label))} />
        </SectionCard>
      </motion.div>

      <Pair delay={0.25}>
        <SectionCard title="Jam ramai" subtitle="Jumlah transaksi per jam — atur jadwal kasir di jam sibuk" icon={<Clock3 />}>
          <HourlyAreaChart points={list(r.hourly)} useSessions height={230} />
        </SectionCard>
        <SectionCard title="Per jenis konsol" icon={<Gamepad2 />}>
          <DonutChart items={byConsole} size={170} />
          {byConsole.length ? (
            <div className="mt-3.5 space-y-1 border-t border-line pt-3">
              {byConsole.map((c) => (
                <div key={c.name} className="flex items-center justify-between gap-3 py-0.5">
                  <span className="text-[13.5px] font-bold">{c.name}</span>
                  <span className="tabular text-[12.5px] text-sub">
                    {Fmt.hours(c.seconds)} · {c.count} sesi
                  </span>
                </div>
              ))}
            </div>
          ) : null}
        </SectionCard>
      </Pair>

      <Pair delay={0.32}>
        <SectionCard title="Performa stasiun" subtitle="Pendapatan · jam main" icon={<Tv />}>
          <RankingBars items={list(r.by_station)} valueLabel={(e) => Fmt.rupiah(e.value)} captionOf={(e) => Fmt.hours(e.seconds)} max={12} />
        </SectionCard>
        <SectionCard title="Produk terlaris" subtitle="Jumlah terjual · pendapatan" icon={<Coffee />}>
          <RankingBars items={list(r.top_products)} valueLabel={(e) => `${e.count}×`} captionOf={(e) => Fmt.rupiahCompact(e.value)} max={10} />
        </SectionCard>
      </Pair>

      <Pair delay={0.38}>
        <SectionCard title="Metode pembayaran" icon={<Wallet />}>
          <DonutChart items={list(r.by_payment_method)} labelOf={Fmt.paymentMethod} />
        </SectionCard>
        <SectionCard title="Per kasir" icon={<UsersRound />}>
          <RankingBars items={list(r.by_cashier)} valueLabel={(e) => Fmt.rupiah(e.value)} captionOf={(e) => `${e.count} trx`} />
        </SectionCard>
      </Pair>

      <motion.div {...fade(0.44)}>
        <BranchesCard />
      </motion.div>
    </div>
  )
}
