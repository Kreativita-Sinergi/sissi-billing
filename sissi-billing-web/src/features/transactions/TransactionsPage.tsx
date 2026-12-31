import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query'
import { ChevronLeft, ChevronRight, Coffee, FileDown, Gamepad2, Receipt, Search, Wallet } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useRef, useState } from 'react'
import { errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { PageHeader, StatCard } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState, Spinner } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { downloadCsv } from '@/lib/csv'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { Transaction } from '@/types/api'
import { SelectBox } from '@/features/catalog/parts'
import { DateRangeBar } from './DateRangeBar'
import { TransactionDetailDialog } from './TransactionDetailDialog'
import { fetchAllTx, fetchTxPage, METHOD_OPTIONS, PAGE_SIZE, STATUS_OPTIONS, todayFilter, txCsvRows, txListKey, type TxFilter } from './transactions'

export default function TransactionsPage() {
  const qc = useQueryClient()
  const [filter, setFilter] = useState<TxFilter>(todayFilter)
  const [searchText, setSearchText] = useState('')
  const [openId, setOpenId] = useState<string | null>(null)
  const [exporting, setExporting] = useState(false)
  const debounce = useRef<ReturnType<typeof setTimeout>>(undefined)
  useEffect(() => () => clearTimeout(debounce.current), [])

  const update = (patch: Partial<TxFilter>) => setFilter((f) => ({ ...f, page: 1, ...patch }))
  const onSearch = (v: string) => {
    setSearchText(v)
    clearTimeout(debounce.current)
    debounce.current = setTimeout(() => update({ search: v.trim() }), 350)
  }

  const q = useQuery({ queryKey: txListKey(filter), queryFn: () => fetchTxPage(filter), placeholderData: keepPreviousData })
  const data = q.data

  const exportCsv = async () => {
    setExporting(true)
    try {
      const items = await fetchAllTx(filter)
      if (items.length === 0) {
        toast.info('Tidak ada transaksi', 'Tidak ada data untuk diekspor pada filter ini.')
        return
      }
      downloadCsv(`transaksi_${filter.from}_${filter.to}.csv`, txCsvRows(items))
      toast.success(`${items.length} transaksi diekspor`)
    } catch (e) {
      toast.error('Gagal ekspor', errorMessage(e))
    } finally {
      setExporting(false)
    }
  }

  return (
    <>
      <PageHeader
        title="Riwayat Transaksi"
        subtitle="Klik baris untuk melihat rincian, mencetak ulang struk, atau membatalkan."
        actions={
          <Button variant="outline" onClick={exportCsv} loading={exporting}>
            {exporting ? null : <FileDown />} Ekspor CSV
          </Button>
        }
      />
      <DateRangeBar from={filter.from} to={filter.to} onChange={(from, to) => update({ from, to })} />
      <div className="mt-3.5 flex flex-wrap gap-2.5">
        <div className="min-w-[260px] flex-1">
          <Input icon={<Search />} placeholder="Cari no. transaksi, stasiun, atau pelanggan…" value={searchText} onChange={(e) => onSearch(e.target.value)} />
        </div>
        <SelectBox className="w-[190px]" value={filter.method} onChange={(e) => update({ method: e.target.value })} aria-label="Metode">
          {METHOD_OPTIONS.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
        </SelectBox>
        <SelectBox className="w-[170px]" value={filter.status} onChange={(e) => update({ status: e.target.value })} aria-label="Status">
          {STATUS_OPTIONS.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
        </SelectBox>
      </div>

      {q.isPending ? (
        <LoadingState />
      ) : q.isError && !data ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => qc.invalidateQueries({ queryKey: qk.transactions })} />
      ) : data ? (
        <>
          <div className="mt-[18px] grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <div className="relative overflow-hidden rounded-[var(--radius-card)] bg-gradient-to-br from-primary-dark to-primary-deep p-4 text-white shadow-[0_14px_30px_-16px_rgb(241_112_44/0.8)]">
              <div className="absolute -top-6 -right-6 size-24 rounded-full bg-white/10" />
              <div className="relative flex items-center gap-3">
                <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-white/20"><Wallet className="size-5" /></div>
                <div className="min-w-0">
                  <p className="truncate text-[12.5px] font-semibold text-white/95">Total lunas</p>
                  <p className="tabular truncate text-[20px] leading-tight font-extrabold">{Fmt.rupiah(data.summary.total)}</p>
                </div>
              </div>
            </div>
            <StatCard label="Jumlah transaksi" value={Fmt.number(data.summary.count)} icon={<Receipt />} tone="bg-lilac text-purple" />
            <StatCard label="Dari sewa" value={Fmt.rupiah(data.summary.rental)} icon={<Gamepad2 />} tone="bg-success-light text-success" />
            <StatCard label="Dari F&B" value={Fmt.rupiah(data.summary.fnb)} icon={<Coffee />} tone="bg-mint text-teal" />
          </div>

          <Card className="mt-[18px] overflow-hidden">
            {data.items.length === 0 ? (
              <EmptyState icon={<Receipt />} title="Tidak ada transaksi" message="Coba ubah rentang tanggal atau filter." />
            ) : (
              <div className={cn('transition-opacity', q.isPlaceholderData && 'opacity-60')}>
                <div className="thin-scroll overflow-x-auto">
                  <table className="w-full min-w-[860px] text-[14px]">
                    <thead>
                      <tr className="bg-peach text-left text-[12.5px] font-extrabold text-sub">
                        <th className="w-[56px] py-3.5 pl-[18px]">No</th>
                        <th className="py-3.5">Transaksi</th>
                        <th className="w-[140px] py-3.5">Stasiun</th>
                        <th className="w-[120px] py-3.5">Lama main</th>
                        <th className="w-[120px] py-3.5">Metode</th>
                        <th className="w-[130px] py-3.5 text-right">Total</th>
                        <th className="w-[110px] py-3.5 pr-[18px] text-right">Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      {data.items.map((t, i) => (
                        <TxRow key={t.id} trx={t} index={(filter.page - 1) * PAGE_SIZE + i + 1} delay={i} onOpen={() => setOpenId(t.id)} />
                      ))}
                    </tbody>
                  </table>
                </div>
                <div className="flex items-center justify-end gap-2 border-t border-line px-[18px] py-3">
                  {q.isFetching ? <Spinner className="mr-auto size-4" /> : null}
                  <span className="text-[13px] text-sub">
                    Hal. {filter.page} dari {data.totalPages} · {Fmt.number(data.total)} transaksi
                  </span>
                  <Button variant="outline" size="icon-sm" aria-label="Halaman sebelumnya" disabled={filter.page <= 1} onClick={() => setFilter((f) => ({ ...f, page: f.page - 1 }))}>
                    <ChevronLeft />
                  </Button>
                  <Button variant="outline" size="icon-sm" aria-label="Halaman berikutnya" disabled={filter.page >= data.totalPages} onClick={() => setFilter((f) => ({ ...f, page: f.page + 1 }))}>
                    <ChevronRight />
                  </Button>
                </div>
              </div>
            )}
          </Card>
        </>
      ) : null}
      <TransactionDetailDialog id={openId} onClose={() => setOpenId(null)} />
    </>
  )
}

function TxRow({ trx: t, index, delay, onOpen }: { trx: Transaction; index: number; delay: number; onOpen: () => void }) {
  const isVoid = t.status === 'void'
  const isSale = !t.session_id
  return (
    <motion.tr
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      transition={{ delay: delay * 0.018, duration: 0.2 }}
      onClick={onOpen}
      tabIndex={0}
      onKeyDown={(e) => e.key === 'Enter' && onOpen()}
      className={cn('cursor-pointer border-t border-line transition-colors hover:bg-surface-alt/70 focus-visible:bg-surface-alt', isVoid && 'text-muted')}
    >
      <td className="py-3 pl-[18px] text-sub">{index}.</td>
      <td className="py-3 pr-3">
        <p className={cn('font-bold', isVoid && 'line-through')}>{t.number}</p>
        <p className="truncate text-[12px] text-sub">
          {Fmt.dateTime(t.created_at)}
          {t.customer_name ? ` · ${t.customer_name}` : ''} · {t.cashier_name}
        </p>
      </td>
      <td className="py-3 pr-3">
        {isSale ? (
          <Pill tone="teal" icon={<Coffee />}>{t.station_name || 'Kasir F&B'}</Pill>
        ) : (
          <span className="font-semibold">{t.station_name || '-'}</span>
        )}
      </td>
      <td className="tabular py-3">{t.play_seconds === 0 ? '-' : Fmt.duration(t.play_seconds)}</td>
      <td className="py-3">{Fmt.paymentMethod(t.payment_method)}</td>
      <td className={cn('tabular py-3 text-right font-extrabold', isVoid && 'line-through')}>{Fmt.rupiah(t.total)}</td>
      <td className="py-3 pr-[18px] text-right">{isVoid ? <Pill tone="danger">Batal</Pill> : <Pill tone="success">Lunas</Pill>}</td>
    </motion.tr>
  )
}
