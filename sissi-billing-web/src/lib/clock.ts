import type { Session } from '@/types/api'

// Jam server. Jam PC kasir bisa saja melenceng; semua hitung mundur memakai
// selisih terhadap `server_time` yang dikirim bersama data stasiun.
let offsetMs = 0

export function syncServerClock(serverTime: string) {
  const t = Date.parse(serverTime)
  if (!Number.isNaN(t)) offsetMs = t - Date.now()
}

export const serverNow = () => Date.now() + offsetMs

function elapsedSinceSnapshot(s: Session, now = serverNow()) {
  if (s.status !== 'running') return 0
  return Math.max(0, Math.floor((now - Date.parse(s.server_time)) / 1000))
}

export const isPackage = (s: Session) => s.billing_mode === 'package'

export function livePlayedSeconds(s: Session, now?: number) {
  return s.played_seconds + elapsedSinceSnapshot(s, now)
}

export function liveRemainingSeconds(s: Session, now?: number): number | null {
  if (s.remaining_seconds == null) return null
  return Math.max(0, s.remaining_seconds - elapsedSinceSnapshot(s, now))
}

/** 0..1 — porsi waktu paket yang sudah terpakai. */
export function sessionProgress(s: Session, now?: number) {
  if (!isPackage(s) || s.booked_minutes === 0) return 0
  return Math.min(1, Math.max(0, livePlayedSeconds(s, now) / (s.booked_minutes * 60)))
}

function billedMinutes(s: Session, playedSeconds: number) {
  if (playedSeconds <= 0) return 0
  let m = Math.ceil(playedSeconds / 60)
  if (m < s.min_minutes) m = s.min_minutes
  if (s.rounding_minutes > 1) m = Math.ceil(m / s.rounding_minutes) * s.rounding_minutes
  return m
}

/**
 * Perkiraan tagihan sewa argo saat ini: angka server pada potret terakhir
 * ditambah menit tagih sejak itu dengan harga yang berlaku sekarang. Server
 * tetap yang menghitung angka finalnya.
 */
export function liveRentalAmount(s: Session, now?: number) {
  if (isPackage(s) || s.status !== 'running') return s.rental_amount
  const extra = billedMinutes(s, livePlayedSeconds(s, now)) - billedMinutes(s, s.played_seconds)
  if (extra <= 0) return s.rental_amount
  const price = s.current_price_per_hour > 0 ? s.current_price_per_hour : s.price_per_hour
  const raw = Math.ceil((price * extra) / 60)
  return s.rental_amount + (raw % 100 === 0 ? raw : (Math.floor(raw / 100) + 1) * 100)
}

export const liveTotal = (s: Session, now?: number) => liveRentalAmount(s, now) + s.fnb_amount

/** Sesi dibayar di muka (server lama: tidak ada field = tidak). */
export const isPrepaid = (s: Session) => !!s.prepaid

/**
 * Tagihan yang belum dibayar. Sesi biasa: seluruh tagihan (argo diperkirakan
 * langsung); sesi bayar di muka: kekurangan dari server (tambah waktu /
 * pesanan yang belum dibayar).
 */
export const liveDue = (s: Session, now?: number) => (isPrepaid(s) ? (s.amount_due ?? 0) : liveTotal(s, now))
