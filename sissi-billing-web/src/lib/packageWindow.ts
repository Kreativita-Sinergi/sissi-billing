import type { RentalPackage } from '@/types/api'

// Hari & jam berlaku paket — aturannya sama dengan server
// (service/package_window.go): yang dibatasi adalah jam MULAI main.

type Window = Pick<RentalPackage, 'available_days' | 'available_start' | 'available_end' | 'utc_offset_minutes'>

const DAYS = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu']

export const hasWindow = (p: Window) => (p.available_days?.length ?? 0) > 0

/** Apakah paket boleh dimulai pada waktu `at` (epoch ms)? Dihitung di zona waktu rental, bukan zona browser. */
export function isPackageOpen(p: Window, at: number) {
  const days = p.available_days ?? []
  if (days.length === 0) return true
  const start = p.available_start ?? 0
  const end = p.available_end ?? 0
  const local = new Date(at + (p.utc_offset_minutes ?? 420) * 60_000)
  const minute = local.getUTCHours() * 60 + local.getUTCMinutes()
  const day = local.getUTCDay() || 7
  if (end > start) return days.includes(day) && minute >= start && minute < end
  // Melewati tengah malam: bagian setelah 00.00 mengikuti hari sebelumnya.
  const prev = day === 1 ? 7 : day - 1
  return (days.includes(day) && minute >= start) || (days.includes(prev) && minute < end)
}

const clock = (m: number) => `${String(Math.floor(m / 60) % 24).padStart(2, '0')}.${String(m % 60).padStart(2, '0')}`

/** "Senin–Jumat 08.30–11.30"; kosong bila paket selalu berlaku. */
export function packageWindowLabel(p: Window) {
  const days = [...(p.available_days ?? [])].sort((a, b) => a - b)
  if (days.length === 0) return ''
  const first = days[0]
  const last = days[days.length - 1]
  const label =
    days.length === 7
      ? 'Setiap hari'
      : days.length > 2 && last - first === days.length - 1
        ? `${DAYS[first - 1]}–${DAYS[last - 1]}`
        : days.map((d) => DAYS[d - 1]).join(', ')
  const start = p.available_start ?? 0
  const end = p.available_end ?? 0
  return start === end ? label : `${label} ${clock(start)}–${clock(end)}`
}
