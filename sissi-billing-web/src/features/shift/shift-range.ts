import { useQuery } from '@tanstack/react-query'
import { api, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Fmt } from '@/lib/format'
import type { Shift } from '@/types/api'

export interface Range {
  from: Date
  to: Date
}

const day = (t: Date) => new Date(t.getFullYear(), t.getMonth(), t.getDate())
const shift = (t: Date, n: number) => new Date(t.getFullYear(), t.getMonth(), t.getDate() + n)

/** Pilihan cepat rentang tanggal (sama dengan DateRangeBar di Flutter). */
export function rangePresets(now: Date): [string, Range][] {
  const today = day(now)
  return [
    ['Hari ini', { from: today, to: today }],
    ['Kemarin', { from: shift(today, -1), to: shift(today, -1) }],
    ['7 hari', { from: shift(today, -6), to: today }],
    ['30 hari', { from: shift(today, -29), to: today }],
    ['Bulan ini', { from: new Date(today.getFullYear(), today.getMonth(), 1), to: today }],
  ]
}

export const defaultRange = (now: Date): Range => rangePresets(now)[2][1]

export const sameRange = (a: Range, b: Range) => Fmt.isoDate(a.from) === Fmt.isoDate(b.from) && Fmt.isoDate(a.to) === Fmt.isoDate(b.to)

export function useShiftHistory(r: Range) {
  const from = Fmt.isoDate(r.from)
  const to = Fmt.isoDate(r.to)
  return useQuery({
    queryKey: [...qk.shifts, from, to],
    queryFn: async () => list(await api.get<Shift[]>('/shifts', { from, to })),
  })
}

export const shiftDuration = (s: Shift, now: number) => Math.max(0, ((s.closed_at ? Date.parse(s.closed_at) : now) - Date.parse(s.opened_at)) / 1000)
