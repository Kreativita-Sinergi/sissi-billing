import { api, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Fmt } from '@/lib/format'
import type { Transaction, TransactionSummary } from '@/types/api'

export interface TxFilter {
  /** YYYY-MM-DD (jam lokal). */
  from: string
  to: string
  search: string
  method: string
  status: string
  page: number
}

export const PAGE_SIZE = 20

export interface TxPage {
  items: Transaction[]
  total: number
  totalPages: number
  summary: TransactionSummary
}

export const txListKey = (f: TxFilter) => [...qk.transactions, 'list', f] as const
export const txDetailKey = (id: string) => [...qk.transactions, 'detail', id] as const

export function todayFilter(): TxFilter {
  const today = Fmt.isoDate(new Date())
  return { from: today, to: today, search: '', method: '', status: '', page: 1 }
}

export async function fetchTxPage(f: TxFilter, limit = PAGE_SIZE): Promise<TxPage> {
  const res = await api.raw<Transaction[] | null>('/transactions', {
    from: f.from,
    to: f.to,
    search: f.search || undefined,
    method: f.method || undefined,
    status: f.status || undefined,
    page: f.page,
    limit,
  })
  const items = list(res.data)
  const total = res.pagination?.total ?? items.length
  return {
    items,
    total,
    totalPages: res.pagination?.total_pages ?? Math.max(1, Math.ceil(total / limit)),
    summary: res.summary ?? { count: 0, total: 0, rental: 0, fnb: 0 },
  }
}

/** Semua transaksi sesuai filter (untuk ekspor), diambil per 200. */
export async function fetchAllTx(f: TxFilter) {
  const out: Transaction[] = []
  for (let page = 1; ; page++) {
    const res = await fetchTxPage({ ...f, page }, 200)
    out.push(...res.items)
    if (page >= res.totalPages || res.items.length === 0) return out
  }
}

export function txCsvRows(items: Transaction[]): unknown[][] {
  return [
    ['No. Transaksi', 'Waktu', 'Stasiun', 'Pelanggan', 'Lama main (menit)', 'Sewa', 'F&B', 'Diskon', 'Pajak', 'Total', 'Metode', 'Status', 'Kasir'],
    ...items.map((t) => [
      t.number,
      Fmt.dateTime(t.created_at),
      t.station_name,
      t.customer_name,
      Math.round(t.play_seconds / 60),
      t.rental_amount,
      t.fnb_amount,
      t.discount,
      t.tax,
      t.total,
      Fmt.paymentMethod(t.payment_method),
      t.status === 'void' ? 'Batal' : 'Lunas',
      t.cashier_name,
    ]),
  ]
}

export const METHOD_OPTIONS = [
  { value: '', label: 'Semua metode' },
  { value: 'cash', label: 'Tunai' },
  { value: 'qris', label: 'QRIS' },
  { value: 'transfer', label: 'Transfer' },
  { value: 'debit', label: 'Kartu Debit' },
  { value: 'balance', label: 'Saldo Member' },
]

export const STATUS_OPTIONS = [
  { value: '', label: 'Semua status' },
  { value: 'paid', label: 'Lunas' },
  { value: 'void', label: 'Dibatalkan' },
]

/** Pilihan rentang cepat, sama dengan DateRangeBar di Flutter. */
export function datePresets() {
  const today = new Date()
  today.setHours(0, 0, 0, 0)
  const ago = (n: number) => {
    const d = new Date(today)
    d.setDate(d.getDate() - n)
    return Fmt.isoDate(d)
  }
  const t = Fmt.isoDate(today)
  return [
    { label: 'Hari ini', from: t, to: t },
    { label: 'Kemarin', from: ago(1), to: ago(1) },
    { label: '7 hari', from: ago(6), to: t },
    { label: '30 hari', from: ago(29), to: t },
    { label: 'Bulan ini', from: Fmt.isoDate(new Date(today.getFullYear(), today.getMonth(), 1)), to: t },
  ]
}

/** "2026-10-28" → Date lokal (bukan UTC). */
export const localDate = (iso: string) => {
  const [y, m, d] = iso.split('-').map(Number)
  return new Date(y, m - 1, d)
}
