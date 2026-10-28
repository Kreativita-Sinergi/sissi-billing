import { AlertTriangle, Banknote, CalendarDays, Download, History, LockKeyhole, Printer, QrCode, Timer, Wallet as Vault, WalletCards } from 'lucide-react'
import { motion } from 'motion/react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { useCurrentShift, useSettings } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { Card, SectionCard } from '@/components/ui/card'
import { Chip, PageHeader, StatCard } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { DateButton } from '@/features/bookings/controls'
import { KpiHighlight } from '@/features/members/KpiHighlight'
import { useNow } from '@/hooks/useNow'
import { downloadCsv } from '@/lib/csv'
import { Fmt } from '@/lib/format'
import { printShift } from '@/lib/receipt'
import { shiftTotalSales } from '@/lib/shift'
import { cn } from '@/lib/utils'
import type { Shift } from '@/types/api'
import { CloseShiftDialog, OpenShiftDialog } from './ShiftDialogs'
import { DiffPill, ShiftDetailDialog, ShiftSummary } from './ShiftSummary'
import { defaultRange, rangePresets, sameRange, shiftDuration, useShiftHistory, type Range } from './shift-range'

export default function ShiftsPage() {
  const current = useCurrentShift()
  const shift = current.data
  const [dlg, setDlg] = useState<'open' | 'close' | null>(null)

  return (
    <div>
      <PageHeader
        title="Shift Kasir"
        subtitle="Buka laci dengan modal awal, tutup dengan menghitung uang fisik. Selisih langsung kelihatan."
        actions={
          current.isSuccess ? (
            shift ? (
              <Button variant="dark" onClick={() => setDlg('close')}>
                <LockKeyhole /> Tutup shift
              </Button>
            ) : (
              <Button onClick={() => setDlg('open')}>
                <Vault /> Buka shift
              </Button>
            )
          ) : null
        }
      />

      {current.isPending ? (
        <LoadingState className="h-[140px]" />
      ) : current.isError ? (
        <ErrorState message={errorMessage(current.error)} onRetry={() => void current.refetch()} />
      ) : shift ? (
        <CurrentShift shift={shift} />
      ) : (
        <NoShift onOpen={() => setDlg('open')} />
      )}

      <ShiftHistory />

      <OpenShiftDialog open={dlg === 'open'} onOpenChange={(o) => !o && setDlg(null)} />
      {shift ? <CloseShiftDialog shift={shift} open={dlg === 'close'} onOpenChange={(o) => !o && setDlg(null)} /> : null}
    </div>
  )
}

function NoShift({ onOpen }: { onOpen: () => void }) {
  return (
    <motion.div initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} className="flex items-center gap-4 rounded-[var(--radius-card)] border border-primary-soft bg-peach p-5">
      <AlertTriangle className="size-[26px] shrink-0 text-primary" />
      <p className="flex-1 text-[14px] leading-relaxed font-semibold">Belum ada shift yang dibuka. Transaksi tetap bisa jalan, tapi tidak masuk hitungan laci kas mana pun.</p>
      <Button onClick={onOpen}>
        <Vault /> Buka shift
      </Button>
    </motion.div>
  )
}

function CurrentShift({ shift }: { shift: Shift }) {
  const settings = useSettings().data
  const now = useNow(30_000)
  const total = shiftTotalSales(shift)
  const methods = Object.entries(shift.by_method ?? {}).sort((a, b) => b[1] - a[1])
  const methodColor: Record<string, string> = { cash: 'bg-success', qris: 'bg-info', transfer: 'bg-purple', debit: 'bg-teal', balance: 'bg-primary' }
  return (
    <div className="space-y-4">
      <div className="grid grid-cols-[repeat(auto-fit,minmax(230px,1fr))] gap-4">
        <KpiHighlight label={`Shift berjalan · ${shift.user_name}`} value={Fmt.rupiah(total)} icon={<Vault />} hint={`Sejak ${Fmt.time(shift.opened_at)} · ${shift.transactions} transaksi`} />
        <StatCard label="Penjualan tunai" value={Fmt.rupiah(shift.cash_sales)} icon={<Banknote />} tone="bg-success-light text-success" progress={total ? shift.cash_sales / total : 0} />
        <StatCard label="Non-tunai" value={Fmt.rupiah(shift.non_cash_sales)} icon={<QrCode />} tone="bg-info-light text-info" progress={total ? shift.non_cash_sales / total : 0} />
        <StatCard label="Kas seharusnya di laci" value={Fmt.rupiah(shift.expected_cash)} icon={<WalletCards />} tone="bg-lilac text-purple" hint={`Modal ${Fmt.rupiah(shift.opening_cash)} + tunai`} />
      </div>

      <SectionCard
        title="Rincian shift berjalan"
        subtitle={`Dibuka ${Fmt.dateTime(shift.opened_at)} · sudah ${Fmt.duration(shiftDuration(shift, now))}${shift.note ? ` · ${shift.note}` : ''}`}
        icon={<Timer />}
        action={
          <Button variant="outline" size="sm" onClick={() => printShift(shift, settings)}>
            <Printer /> Cetak sementara
          </Button>
        }
        bodyClassName="grid gap-5 md:grid-cols-2"
      >
        <ShiftSummary shift={shift} />
        <div>
          <p className="mb-3 text-[13px] font-bold">Penjualan per metode bayar</p>
          {methods.length === 0 ? (
            <p className="rounded-xl border border-dashed border-line-strong px-4 py-6 text-center text-[13.5px] text-sub">Belum ada transaksi di shift ini.</p>
          ) : (
            <div className="space-y-3">
              {methods.map(([k, v]) => (
                <div key={k}>
                  <div className="mb-1 flex justify-between text-[13px]">
                    <span className="font-semibold">{Fmt.paymentMethod(k)}</span>
                    <span className="tabular font-bold">
                      {Fmt.rupiah(v)} <span className="font-semibold text-muted">· {total ? Math.round((v / total) * 100) : 0}%</span>
                    </span>
                  </div>
                  <div className="h-2 overflow-hidden rounded-full bg-surface-alt">
                    <motion.div className={cn('h-full rounded-full', methodColor[k] ?? 'bg-charcoal')} initial={{ width: 0 }} animate={{ width: `${total ? (v / total) * 100 : 0}%` }} transition={{ duration: 0.6, ease: 'easeOut' }} />
                  </div>
                </div>
              ))}
            </div>
          )}
          {shift.topup_cash + shift.topup_non_cash > 0 ? (
            <p className="mt-4 text-[12.5px] text-sub">
              Isi ulang saldo member: <b className="tabular text-ink">{Fmt.rupiah(shift.topup_cash + shift.topup_non_cash)}</b> (tunai {Fmt.rupiah(shift.topup_cash)}) — bukan penjualan, tapi tunainya masuk laci.
            </p>
          ) : null}
        </div>
      </SectionCard>
    </div>
  )
}

function ShiftHistory() {
  const now = useNow(60_000)
  const [range, setRange] = useState<Range>(() => defaultRange(new Date()))
  const [detail, setDetail] = useState<Shift | null>(null)
  const q = useShiftHistory(range)
  const closed = (q.data ?? []).filter((s) => s.status === 'closed')
  const presets = rangePresets(new Date(now))
  const totalSales = closed.reduce((a, s) => a + shiftTotalSales(s), 0)
  const totalDiff = closed.reduce((a, s) => a + (s.difference ?? 0), 0)
  const mismatched = closed.filter((s) => (s.difference ?? 0) !== 0).length

  const exportCsv = () =>
    downloadCsv(`shift-${Fmt.isoDate(range.from)}_${Fmt.isoDate(range.to)}.csv`, [
      ['Kasir', 'Dibuka', 'Ditutup', 'Ditutup oleh', 'Transaksi', 'Batal', 'Tunai', 'Non-tunai', 'Total penjualan', 'Isi ulang tunai', 'Isi ulang non-tunai', 'Modal awal', 'Kas seharusnya', 'Kas dihitung', 'Selisih', 'Catatan'],
      ...closed.map((s) => [
        s.user_name,
        Fmt.dateTime(s.opened_at),
        s.closed_at ? Fmt.dateTime(s.closed_at) : '',
        s.closed_by,
        s.transactions,
        s.voided,
        s.cash_sales,
        s.non_cash_sales,
        shiftTotalSales(s),
        s.topup_cash,
        s.topup_non_cash,
        s.opening_cash,
        s.expected_cash,
        s.closing_cash ?? '',
        s.difference ?? '',
        s.note,
      ]),
    ])

  const field = 'flex h-9 items-center gap-2 rounded-full border border-line-strong bg-white px-3.5 text-[13px] font-bold hover:border-primary'

  return (
    <div className="mt-7">
      <div className="mb-3 flex items-center gap-2">
        <History className="size-[18px] text-primary" />
        <h2 className="text-[16px] font-extrabold">Riwayat shift</h2>
      </div>
      <div className="mb-4 flex flex-wrap items-center gap-2">
        {presets.map(([label, r]) => (
          <Chip key={label} selected={sameRange(r, range)} onClick={() => setRange(r)}>
            {label}
          </Chip>
        ))}
        <span className="mx-1 h-6 w-px bg-line-strong" />
        <DateButton value={range.from} max={range.to} onChange={(from) => setRange((r) => ({ ...r, from }))} className={field} title="Dari tanggal">
          <CalendarDays className="size-4 text-primary" /> {Fmt.date(range.from)}
        </DateButton>
        <span className="text-sub">–</span>
        <DateButton value={range.to} min={range.from} max={new Date(now)} onChange={(to) => setRange((r) => ({ ...r, to }))} className={field} title="Sampai tanggal">
          {Fmt.date(range.to)}
        </DateButton>
        <div className="flex-1" />
        {closed.length > 0 ? (
          <Button variant="outline" size="sm" onClick={exportCsv}>
            <Download /> Ekspor CSV
          </Button>
        ) : null}
      </div>

      {q.isPending ? (
        <LoadingState className="h-[160px]" />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : closed.length === 0 ? (
        <Card>
          <EmptyState icon={<Vault />} title="Belum ada shift yang ditutup" message="Shift yang sudah ditutup pada rentang tanggal ini akan tampil di sini, lengkap dengan selisih kasnya." />
        </Card>
      ) : (
        <>
          <div className="mb-3 flex flex-wrap gap-x-5 gap-y-1 px-1 text-[13px] text-sub">
            <span>
              <b className="text-ink">{closed.length}</b> shift ditutup
            </span>
            <span>
              Total penjualan <b className="tabular text-ink">{Fmt.rupiah(totalSales)}</b>
            </span>
            <span>
              Selisih kas{' '}
              <b className={cn('tabular', totalDiff === 0 ? 'text-success' : totalDiff > 0 ? 'text-info' : 'text-danger')}>
                {totalDiff === 0 ? 'Rp0' : `${totalDiff > 0 ? '+' : '-'}${Fmt.rupiah(Math.abs(totalDiff))}`}
              </b>
              {mismatched ? ` (${mismatched} shift tidak pas)` : ''}
            </span>
          </div>
          <div className="space-y-2.5">
            {closed.map((s, i) => (
              <motion.button
                key={s.id}
                initial={{ opacity: 0, y: 8 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: Math.min(i, 15) * 0.03 }}
                onClick={() => setDetail(s)}
                className="flex w-full items-center gap-4 rounded-[var(--radius-card)] border border-line bg-white px-[18px] py-3.5 text-left shadow-[var(--shadow-card)] transition-all hover:-translate-y-px hover:border-primary-soft"
              >
                <div className="grid size-[42px] shrink-0 place-items-center rounded-xl bg-primary-light text-primary">
                  <Vault className="size-5" />
                </div>
                <div className="min-w-0 flex-1">
                  <p className="truncate font-extrabold">{s.user_name}</p>
                  <p className="truncate text-[12.5px] text-sub">
                    {Fmt.dateTime(s.opened_at)} – {s.closed_at ? Fmt.time(s.closed_at) : '…'} · {s.transactions} transaksi
                  </p>
                </div>
                <span className="hidden w-[110px] shrink-0 text-right text-[12.5px] text-sub lg:block">{Fmt.duration(shiftDuration(s, now))}</span>
                <span className="tabular w-[150px] shrink-0 text-right font-extrabold">{Fmt.rupiah(shiftTotalSales(s))}</span>
                <span className="flex w-[110px] shrink-0 justify-end">
                  <DiffPill diff={s.difference} />
                </span>
              </motion.button>
            ))}
          </div>
        </>
      )}

      <ShiftDetailDialog shift={detail} onClose={() => setDetail(null)} />
    </div>
  )
}
