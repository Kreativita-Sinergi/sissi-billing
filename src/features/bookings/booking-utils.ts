import type { Tone } from '@/components/ui/badges'
import type { Booking, BookingStatus } from '@/types/api'

// Jadwal ditampilkan dari jam 08:00 sampai 02:00 esok hari (sama dengan Flutter).
export const FIRST_HOUR = 8
export const HOURS = 18
export const HOUR_WIDTH = 92
export const ROW_HEIGHT = 58
export const HEADER_HEIGHT = 40
export const LABEL_WIDTH = 150
export const TIMELINE_WIDTH = HOURS * HOUR_WIDTH

export const DURATION_CHOICES = [60, 120, 180, 240, 360]

export const bookingStatusLabel: Record<BookingStatus, string> = {
  booked: 'Dipesan',
  checked_in: 'Sudah datang',
  cancelled: 'Dibatalkan',
  no_show: 'Tidak datang',
}

export const bookingTone = (s: BookingStatus): Tone => (s === 'booked' ? 'primary' : s === 'checked_in' ? 'success' : 'neutral')

export const isActiveBooking = (b: Booking) => b.status === 'booked'

export const startOfDay = (d: Date) => new Date(d.getFullYear(), d.getMonth(), d.getDate())
export const addDays = (d: Date, n: number) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)
export const sameDay = (a: Date, b: Date) => a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()

/** Titik nol jadwal: jam 08:00 pada tanggal terpilih. */
export const timelineOrigin = (date: Date) => new Date(date.getFullYear(), date.getMonth(), date.getDate(), FIRST_HOUR)

/** Posisi x (px) sebuah waktu pada jadwal. */
export const xOf = (origin: Date, t: string | Date | number) => ((new Date(t).getTime() - origin.getTime()) / 60000) * (HOUR_WIDTH / 60)

/**
 * Booking yang tampil untuk satu tanggal: sepanjang tanggal itu ditambah dini
 * hari esoknya sampai jam 02:00 (ujung jadwal), supaya booking tengah malam
 * tidak hilang dari daftar.
 */
export function bookingsForDay(all: Booking[], date: Date) {
  const from = startOfDay(date).getTime()
  const to = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1, FIRST_HOUR + HOURS - 24).getTime()
  return all
    .filter((b) => {
      const t = Date.parse(b.start_at)
      return t >= from && t < to
    })
    .sort((a, b) => Date.parse(a.start_at) - Date.parse(b.start_at))
}

/** Setengah jam berikutnya yang masih bisa dipesan (minimal 30 menit lagi). */
export function nextSlot(now: number) {
  const n = new Date(now + 30 * 60000)
  const d = new Date(n.getFullYear(), n.getMonth(), n.getDate(), n.getHours(), n.getMinutes() < 30 ? 30 : 0)
  if (n.getMinutes() >= 30) d.setHours(d.getHours() + 1)
  return d
}

/** Booking aktif lain di stasiun yang sama yang waktunya bertumpuk. */
export function findOverlap(all: Booking[], stationId: string, start: Date, minutes: number, excludeId?: string) {
  const s = start.getTime()
  const e = s + minutes * 60000
  return all.find((b) => b.id !== excludeId && b.station_id === stationId && isActiveBooking(b) && Date.parse(b.start_at) < e && Date.parse(b.end_at) > s)
}
