// Format angka, uang, durasi, dan tanggal untuk tampilan (bahasa Indonesia).
// Padanan `Fmt` di kasir Flutter.

const rupiahFmt = new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', maximumFractionDigits: 0 })
const numberFmt = new Intl.NumberFormat('id-ID')

/** Rp15.000 (tanpa spasi, seperti kasir Flutter). */
export const rupiah = (v: number) => rupiahFmt.format(v).replace(/\s/g, '')
export const number = (v: number) => numberFmt.format(v)

function trim(v: number) {
  const s = v.toFixed(v >= 100 ? 0 : 1).replace('.', ',')
  return s.endsWith(',0') ? s.slice(0, -2) : s
}

/** Rp1,2jt · Rp850rb — untuk sumbu grafik dan kartu kecil. */
export function rupiahCompact(value: number) {
  const v = Math.abs(value)
  const sign = value < 0 ? '-' : ''
  if (v >= 1e9) return `${sign}Rp${trim(v / 1e9)}M`
  if (v >= 1e6) return `${sign}Rp${trim(v / 1e6)}jt`
  if (v >= 1e3) return `${sign}Rp${trim(v / 1e3)}rb`
  return `${sign}Rp${Math.trunc(v)}`
}

const pad = (n: number) => String(n).padStart(2, '0')

/** 01:05:09 — jam selalu tampil supaya digit tidak melompat. */
export function clock(seconds: number) {
  const s = Math.max(0, Math.floor(seconds))
  return `${pad(Math.floor(s / 3600))}:${pad(Math.floor((s % 3600) / 60))}:${pad(s % 60)}`
}

/** 2 jam 15 mnt · 45 mnt */
export function duration(seconds: number) {
  const minutes = Math.round(seconds / 60)
  const h = Math.floor(minutes / 60)
  const m = minutes % 60
  if (h > 0 && m > 0) return `${h} jam ${m} mnt`
  if (h > 0) return `${h} jam`
  return `${m} mnt`
}

export const minutes = (m: number) => duration(m * 60)
export const hours = (seconds: number) => `${trim(seconds / 3600)} jam`

const toDate = (t: string | Date) => (t instanceof Date ? t : new Date(t))
const dtf = (opts: Intl.DateTimeFormatOptions) => new Intl.DateTimeFormat('id-ID', opts)
const timeF = dtf({ hour: '2-digit', minute: '2-digit', hour12: false })
const dateF = dtf({ day: 'numeric', month: 'short', year: 'numeric' })
const dayLongF = dtf({ weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })
const dayShortF = dtf({ weekday: 'short', day: 'numeric', month: 'numeric' })

export const time = (t: string | Date) => timeF.format(toDate(t)).replace('.', ':')
export const date = (t: string | Date) => dateF.format(toDate(t))
export const dateTime = (t: string | Date) => `${date(t)} · ${time(t)}`
export const dayLong = (t: string | Date) => dayLongF.format(toDate(t))
export const dayShort = (t: string | Date) => dayShortF.format(toDate(t))

/** YYYY-MM-DD menurut jam lokal (untuk query `from`/`to`). */
export function isoDate(t: Date) {
  return `${t.getFullYear()}-${pad(t.getMonth() + 1)}-${pad(t.getDate())}`
}

export function ago(t: string | Date) {
  const diff = (Date.now() - toDate(t).getTime()) / 1000
  if (diff < 45) return 'baru saja'
  if (diff < 3600) return `${Math.floor(diff / 60)} mnt lalu`
  if (diff < 86400) return `${Math.floor(diff / 3600)} jam lalu`
  if (diff < 7 * 86400) return `${Math.floor(diff / 86400)} hari lalu`
  return date(t)
}

export function paymentMethod(m: string) {
  switch (m) {
    case 'cash': return 'Tunai'
    case 'qris': return 'QRIS'
    case 'transfer': return 'Transfer'
    case 'debit': return 'Kartu Debit'
    case 'balance': return 'Saldo Member'
    default: return m
  }
}

export const Fmt = {
  rupiah, number, rupiahCompact, clock, duration, minutes, hours,
  time, date, dateTime, dayLong, dayShort, isoDate, ago, paymentMethod,
}
