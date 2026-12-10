import { CLASSES } from '@/lib/stationKind'
import type { RateRule } from '@/types/api'

// Helper bersama halaman Stasiun & Tarif dan Produk F&B (padanan Flutter).

/** Kelas stasiun untuk tarif & paket: konsol lalu kelas PC warnet. */
export const CONSOLE_TYPES = [...CLASSES.console, ...CLASSES.pc]
export const PRODUCT_CATEGORIES = ['Makanan', 'Minuman', 'Snack', 'Lainnya']
export const DAY_NAMES = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']

/** "15" / "1.500" → angka; kosong / bukan angka → null. */
export function toInt(v: string) {
  const s = v.replace(/\./g, '').trim()
  if (!/^\d+$/.test(s)) return null
  return Number(s)
}

export const hhmm = (minute: number) =>
  `${String(Math.floor(minute / 60) % 24).padStart(2, '0')}:${String(minute % 60).padStart(2, '0')}`

export const parseHhmm = (v: string) => {
  const [h, m] = v.split(':').map(Number)
  return (h || 0) * 60 + (m || 0)
}

export const ruleTimeLabel = (r: Pick<RateRule, 'start_minute' | 'end_minute'>) => `${hhmm(r.start_minute)}–${hhmm(r.end_minute)}`

export function ruleDaysLabel(days: number[]) {
  const sorted = [...days].sort((a, b) => a - b)
  if (sorted.length === 7) return 'Setiap hari'
  if (sorted.join('') === '12345') return 'Senin–Jumat'
  if (sorted.join('') === '67') return 'Akhir pekan'
  return sorted.map((d) => DAY_NAMES[d - 1]).join(', ')
}

/** Tagihan argo untuk `played` menit — sama dengan hitungan server (dibulatkan ke Rp100 ke atas). */
export function simulateBill(pricePerHour: number, minMinutes: number, rounding: number, played: number) {
  const round = Math.min(60, Math.max(1, rounding))
  let m = Math.max(played, minMinutes)
  m = Math.ceil(m / round) * round
  const raw = Math.ceil((pricePerHour * m) / 60)
  return raw % 100 === 0 ? raw : (Math.floor(raw / 100) + 1) * 100
}

/** Harga dibulatkan turun ke Rp500 (untuk preset tarif khusus). */
export const round500 = (v: number) => Math.floor(Math.round(v) / 500) * 500

export type StockLevel = 'free' | 'out' | 'low' | 'ok'

export function stockLevel(stock: number | null): StockLevel {
  if (stock == null) return 'free'
  if (stock <= 0) return 'out'
  if (stock <= 5) return 'low'
  return 'ok'
}
