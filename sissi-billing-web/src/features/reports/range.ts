import { create } from 'zustand'
import { Fmt } from '@/lib/format'
import type { MonthlyRecap, MonthRecap, Report } from '@/types/api'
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
    { label: 'Bulan lalu', ...monthRange(t.getFullYear(), t.getMonth() - 1, t) },
  ]
}

export const MONTHS = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember']

/** Rentang satu bulan penuh (month 0–11, boleh negatif/lebih), dipotong sampai [today]. */
export function monthRange(year: number, month: number, today: Date): { from: string; to: string } {
  const first = new Date(year, month, 1)
  const last = new Date(first.getFullYear(), first.getMonth() + 1, 0)
  const t = startOfDay(today)
  return { from: Fmt.isoDate(first), to: Fmt.isoDate(last > t ? t : last) }
}

/** "2026-03" → "Maret 2026". */
export const monthLabel = (ym: string) => {
  const [y, m] = ym.split('-').map(Number)
  return `${MONTHS[(m ?? 1) - 1]} ${y}`
}

interface RangeState {
  from: string
  to: string
  set: (from: string, to: string) => void
}

/** Rentang laporan bertahan selama aplikasi terbuka (seperti ReportRange di Flutter). Default 7 hari. */
// Bawaan: 7 hari (indeks 2).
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

/** Ekspor rekap bulanan satu tahun ke CSV. */
export function exportMonthlyCsv(r: MonthlyRecap) {
  const row = (label: string, m: MonthRecap) => [label, m.revenue, m.rental, m.fnb, m.discount, m.transactions, m.sessions, hours1(m.play_seconds), m.topups, m.balance_used, m.cash_in, m.voided]
  downloadCsv(`rekap_bulanan_${r.year}.csv`, [
    ['Rekap bulanan Sissi Billing', String(r.year)],
    [],
    ['Bulan', 'Pendapatan', 'Sewa', 'F&B', 'Diskon', 'Transaksi', 'Sesi', 'Jam main', 'Isi ulang saldo', 'Dibayar pakai saldo', 'Uang masuk', 'Dibatalkan'],
    ...r.months.map((m) => row(MONTHS[m.month - 1], m)),
    row('Total', r.total),
  ])
}
