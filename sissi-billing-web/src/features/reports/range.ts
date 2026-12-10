import { create } from 'zustand'
import { Fmt } from '@/lib/format'
import type { Report } from '@/types/api'
import { downloadCsv } from '@/lib/csv'
import { list } from '@/api/client'

/** Hari lokal (jam 00:00). */
export const startOfDay = (t: Date) => new Date(t.getFullYear(), t.getMonth(), t.getDate())
export const addDays = (t: Date, n: number) => new Date(t.getFullYear(), t.getMonth(), t.getDate() + n)

export { parseDay } from '@/features/dashboard/chartUtils'

export interface Preset {
  label: string
  from: string
  to: string
}

export function presets(today: Date): Preset[] {
  const t = startOfDay(today)
  const iso = Fmt.isoDate
  return [
    { label: 'Hari ini', from: iso(t), to: iso(t) },
    { label: 'Kemarin', from: iso(addDays(t, -1)), to: iso(addDays(t, -1)) },
    { label: '7 hari', from: iso(addDays(t, -6)), to: iso(t) },
    { label: '30 hari', from: iso(addDays(t, -29)), to: iso(t) },
    { label: 'Bulan ini', from: iso(new Date(t.getFullYear(), t.getMonth(), 1)), to: iso(t) },
  ]
}

interface RangeState {
  from: string
  to: string
  set: (from: string, to: string) => void
}

/** Rentang laporan bertahan selama aplikasi terbuka (seperti ReportRange di Flutter). Default 7 hari. */
export const useReportRange = create<RangeState>()((set) => {
  const p = presets(new Date())[2]
  return { from: p.from, to: p.to, set: (from, to) => set(from <= to ? { from, to } : { from: to, to: from }) }
})

const hours1 = (s: number) => (s / 3600).toFixed(1).replace('.', ',')

/** Ekspor seluruh laporan ke satu CSV bersekat (ringkasan + tiap rincian). */
export function exportReportCsv(r: Report) {
  const section = (title: string, header: string[], rows: unknown[][]) => [[], [title], header, ...rows]
  downloadCsv(`laporan_${r.from}_${r.to}.csv`, [
    ['Laporan Sissi Billing', `${r.from} s/d ${r.to}`],
    ['Pendapatan', r.revenue],
    ['Sewa', r.rental],
    ['F&B', r.fnb],
    ['Diskon', r.discount],
    ['Transaksi', r.transactions],
    ['Sesi', r.sessions],
    ['Jam main', hours1(r.play_seconds)],
    ['Transaksi dibatalkan', r.voided],
    ['Isi ulang saldo', r.topups],
    ['Dibayar pakai saldo', r.balance_used],
    ...section('Harian', ['Tanggal', 'Pendapatan', 'Transaksi'], list(r.daily).map((p) => [p.label, p.revenue, p.sessions])),
    ...section('Per jam', ['Jam', 'Pendapatan', 'Transaksi'], list(r.hourly).map((p) => [`${p.label}:00`, p.revenue, p.sessions])),
    ...section('Per stasiun', ['Stasiun', 'Pendapatan', 'Sesi', 'Jam main'], list(r.by_station).map((e) => [e.name, e.value, e.count, hours1(e.seconds)])),
    ...section('Per konsol', ['Konsol', 'Pendapatan', 'Sesi', 'Jam main'], list(r.by_console).map((e) => [e.name, e.value, e.count, hours1(e.seconds)])),
    ...section('Metode bayar', ['Metode', 'Total', 'Transaksi'], list(r.by_payment_method).map((e) => [Fmt.paymentMethod(e.name), e.value, e.count])),
    ...section('Produk terlaris', ['Produk', 'Pendapatan', 'Terjual'], list(r.top_products).map((e) => [e.name, e.value, e.count])),
    ...section('Per kasir', ['Kasir', 'Total', 'Transaksi'], list(r.by_cashier).map((e) => [e.name, e.value, e.count])),
  ])
}
