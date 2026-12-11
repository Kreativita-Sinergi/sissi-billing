import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { CalendarRange, ChevronLeft, ChevronRight, FileDown } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { MonthRecap, MonthlyRecap } from '@/types/api'
import { exportMonthlyCsv, monthRange, MONTHS } from './range'

/**
 * Rekap keuangan per bulan dalam satu tahun (seperti tutup buku POS). Klik
 * sebuah bulan untuk membuka laporan lengkap bulan itu.
 */
export function MonthlyRecapCard({ onPickMonth }: { onPickMonth: (from: string, to: string) => void }) {
  const thisYear = new Date().getFullYear()
  const [year, setYear] = useState(thisYear)
  const q = useQuery({
    queryKey: [...qk.reports, 'monthly', year],
    queryFn: () => api.get<MonthlyRecap>('/reports/monthly', { year: String(year) }),
    placeholderData: keepPreviousData,
  })
  const r = q.data
  const now = new Date()
  const months = (r?.months ?? []).filter((m) => year < now.getFullYear() || m.month <= now.getMonth() + 1)
  const best = Math.max(1, ...months.map((m) => m.revenue))

  return (
    <SectionCard
      title="Rekap bulanan"
      subtitle="Pendapatan & uang masuk tiap bulan — klik bulan untuk laporan lengkapnya"
      icon={<CalendarRange />}
      action={
        <div className="flex items-center gap-1.5">
          <Button variant="outline" size="icon-sm" onClick={() => setYear((y) => y - 1)} aria-label="Tahun sebelumnya" disabled={year <= 2024}>
            <ChevronLeft />
          </Button>
          <span className="tabular w-[52px] text-center text-[14px] font-extrabold">{year}</span>
          <Button variant="outline" size="icon-sm" onClick={() => setYear((y) => y + 1)} aria-label="Tahun berikutnya" disabled={year >= thisYear}>
            <ChevronRight />
          </Button>
          <Button
            variant="outline"
            size="sm"
            disabled={!r}
            onClick={() => {
              if (!r) return
              exportMonthlyCsv(r)
              toast.success('Rekap diekspor', `rekap_bulanan_${r.year}.csv`)
            }}
          >
            <FileDown /> CSV
          </Button>
        </div>
      }
    >
      {q.isPending ? (
        <LoadingState className="h-[220px]" />
      ) : q.isError && !r ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : r ? (
        <div className="thin-scroll overflow-x-auto">
          <table className="w-full min-w-[760px] text-[13.5px]">
            <thead>
              <tr className="border-b border-line text-left text-[12px] text-sub">
                <th className="py-2 pr-3 font-bold">Bulan</th>
                <th className="py-2 pr-3 text-right font-bold">Pendapatan</th>
                <th className="py-2 pr-3 text-right font-bold">Sewa</th>
                <th className="py-2 pr-3 text-right font-bold">F&B</th>
                <th className="py-2 pr-3 text-right font-bold">Diskon</th>
                <th className="py-2 pr-3 text-right font-bold">Transaksi</th>
                <th className="py-2 pr-3 text-right font-bold">Jam main</th>
                <th className="py-2 text-right font-bold" title="Pendapatan − dibayar pakai saldo + isi ulang saldo">
                  Uang masuk
                </th>
              </tr>
            </thead>
            <tbody>
              {months.map((m) => (
                <Row key={m.month} m={m} label={MONTHS[m.month - 1]} best={best} onClick={() => {
                  const range = monthRange(year, m.month - 1, now)
                  onPickMonth(range.from, range.to)
                  window.scrollTo({ top: 0, behavior: 'smooth' })
                }} />
              ))}
              <Row m={r.total} label={`Total ${year}`} total />
            </tbody>
          </table>
        </div>
      ) : null}
    </SectionCard>
  )
}

function Row({ m, label, best, total, onClick }: { m: MonthRecap; label: string; best?: number; total?: boolean; onClick?: () => void }) {
  const empty = !total && m.transactions === 0 && m.topups === 0
  return (
    <tr
      onClick={onClick}
      className={cn(
        'border-b border-line last:border-0',
        onClick && 'cursor-pointer hover:bg-surface-alt',
        total && 'bg-peach/60 font-extrabold',
        empty && 'text-muted',
      )}
    >
      <td className="py-2.5 pr-3 font-bold">
        {label}
        {best && !empty ? (
          <span className="mt-1 block h-1 rounded-full bg-primary/80" style={{ width: `${Math.max(4, (m.revenue * 100) / best)}%` }} />
        ) : null}
      </td>
      <td className="tabular py-2.5 pr-3 text-right font-bold">{Fmt.rupiah(m.revenue)}</td>
      <td className="tabular py-2.5 pr-3 text-right">{Fmt.rupiah(m.rental)}</td>
      <td className="tabular py-2.5 pr-3 text-right">{Fmt.rupiah(m.fnb)}</td>
      <td className="tabular py-2.5 pr-3 text-right">{Fmt.rupiah(m.discount)}</td>
      <td className="tabular py-2.5 pr-3 text-right">
        {Fmt.number(m.transactions)}
        {m.voided > 0 ? <span className="text-danger"> · {m.voided} batal</span> : null}
      </td>
      <td className="tabular py-2.5 pr-3 text-right">{Fmt.hours(m.play_seconds)}</td>
      <td className="tabular py-2.5 text-right font-bold text-success">{Fmt.rupiah(m.cash_in)}</td>
    </tr>
  )
}
