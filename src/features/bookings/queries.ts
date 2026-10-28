import { useQuery } from '@tanstack/react-query'
import { api, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Fmt } from '@/lib/format'
import type { Booking } from '@/types/api'
import { addDays, bookingsForDay } from './booking-utils'

export interface BookingBody {
  station_id: string
  member_id?: string
  customer_name: string
  phone: string
  start_at: string
  duration_minutes: number
  package_id?: string
  note: string
}

/**
 * Booking pada satu tanggal (ditambah dini hari esoknya). `to` di server
 * inklusif, jadi dua hari diambil lalu disaring di klien.
 */
export function useBookingsOn(date: Date) {
  const key = Fmt.isoDate(date)
  return useQuery({
    queryKey: [...qk.bookings, key],
    queryFn: async () => list(await api.get<Booking[]>('/bookings', { from: key, to: Fmt.isoDate(addDays(date, 1)) })),
    select: (all) => bookingsForDay(all, date),
  })
}

export const bookingApi = {
  save: (id: string | undefined, body: BookingBody) => (id ? api.put<Booking>(`/bookings/${id}`, body) : api.post<Booking>('/bookings', body)),
  cancel: (id: string) => api.post<Booking>(`/bookings/${id}/cancel`),
  noShow: (id: string) => api.post<Booking>(`/bookings/${id}/no-show`),
}
