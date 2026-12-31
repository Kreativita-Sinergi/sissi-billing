import { CalendarDays, CalendarPlus, CalendarRange, ChevronLeft, ChevronRight, Clock3, UserCheck } from 'lucide-react'
import { useStationAccess } from '@/hooks/useStationAccess'
import { motion } from 'motion/react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { useNow } from '@/hooks/useNow'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { sortStations, useRealtime } from '@/store/realtime'
import type { Booking } from '@/types/api'
import { BookingDetailDialog, BookingFormDialog } from './BookingDialogs'
import { addDays, bookingStatusLabel, bookingTone, isActiveBooking, sameDay, startOfDay } from './booking-utils'
import { DateButton } from './controls'
import { useBookingsOn } from './queries'
import { Timeline } from './Timeline'

type FormState = { booking?: Booking; stationId?: string; start?: Date } | null

export default function BookingsPage() {
  const now = useNow(30_000)
  const [date, setDate] = useState(() => startOfDay(new Date()))
  const [form, setForm] = useState<FormState>(null)
  const [detail, setDetail] = useState<Booking | null>(null)
  const stationsMap = useRealtime((s) => s.stations)
  const access = useStationAccess()
  const stations = sortStations(stationsMap).filter((s) => s.is_active && access.allows(s))
  const q = useBookingsOn(date)
  const bookings = q.data ?? []
  const today = sameDay(date, new Date(now))

  const newBooking = () => setForm({ start: today ? undefined : new Date(date.getFullYear(), date.getMonth(), date.getDate(), 19) })

  return (
    <div>
      <PageHeader
        title="Booking"
        subtitle="Klik slot kosong di jadwal untuk memesan. Booking yang tidak datang otomatis dilepas setelah masa tunggu."
        actions={
          <Button onClick={newBooking}>
            <CalendarPlus /> Booking baru
          </Button>
        }
      />

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <Button variant="outline" size="icon" onClick={() => setDate((d) => addDays(d, -1))} aria-label="Hari sebelumnya">
          <ChevronLeft />
        </Button>
        <DateButton
          value={date}
          onChange={(d) => setDate(startOfDay(d))}
          min={new Date(2024, 0, 1)}
          max={addDays(new Date(now), 120)}
          title="Pilih tanggal"
          className="flex items-center gap-2 rounded-xl px-3 py-2 text-[17px] font-extrabold hover:bg-white"
        >
          <CalendarDays className="size-[18px] text-primary" />
          {Fmt.dayLong(date)}
        </DateButton>
        <Button variant="outline" size="icon" onClick={() => setDate((d) => addDays(d, 1))} aria-label="Hari berikutnya">
          <ChevronRight />
        </Button>
        {!today ? (
          <Button variant="ghost" size="sm" onClick={() => setDate(startOfDay(new Date(now)))}>
            Hari ini
          </Button>
        ) : (
          <Pill tone="primary">Hari ini</Pill>
        )}
        <div className="flex-1" />
        <Legend />
      </div>

      {q.isPending ? (
        <LoadingState className="h-[300px]" />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.3 }} className="space-y-5">
          {stations.length === 0 ? (
            <EmptyState icon={<CalendarRange />} title="Belum ada stasiun aktif" message="Tambahkan stasiun di menu Stasiun & Tarif supaya bisa menerima booking." />
          ) : (
            <Timeline
              date={date}
              stations={stations}
              bookings={bookings}
              ready={!q.isPending}
              now={now}
              onSlot={(stationId, start) => setForm({ stationId, start })}
              onOpen={setDetail}
            />
          )}
          <BookingList bookings={bookings} now={now} today={today} onOpen={setDetail} />
        </motion.div>
      )}

      <BookingFormDialog open={!!form} onOpenChange={(o) => !o && setForm(null)} booking={form?.booking} stationId={form?.stationId} start={form?.start} />
      <BookingDetailDialog
        booking={detail}
        onClose={() => setDetail(null)}
        onEdit={(b) => {
          setDetail(null)
          setForm({ booking: b })
        }}
      />
    </div>
  )
}

function Legend() {
  const items: [string, string][] = [
    ['bg-gradient-to-r from-primary-dark to-primary-deep', 'Booking'],
    ['bg-success', 'Sedang main'],
    ['bg-muted', 'Selesai / batal'],
  ]
  return (
    <div className="flex flex-wrap items-center gap-3">
      {items.map(([c, l]) => (
        <span key={l} className="flex items-center gap-1.5 text-[12.5px] text-sub">
          <span className={cn('size-2.5 rounded-[3px]', c)} />
          {l}
        </span>
      ))}
      <span className="flex items-center gap-1.5 text-[12.5px] text-sub">
        <span className="h-2.5 w-0.5 rounded bg-danger" />
        Sekarang
      </span>
    </div>
  )
}

function relative(b: Booking, now: number) {
  const m = Math.trunc((Date.parse(b.start_at) - now) / 60000)
  if (Date.parse(b.end_at) < now) return null
  if (m > 0) return m <= 180 ? { text: `${Fmt.minutes(m)} lagi`, late: false } : null
  return { text: `terlambat ${Fmt.minutes(-m)}`, late: true }
}

function BookingList({ bookings, now, today, onOpen }: { bookings: Booking[]; now: number; today: boolean; onOpen: (b: Booking) => void }) {
  const waiting = bookings.filter(isActiveBooking).length
  const came = bookings.filter((b) => b.status === 'checked_in').length
  return (
    <SectionCard
      title="Daftar booking"
      subtitle={`${waiting} menunggu · ${came} sudah datang`}
      icon={<CalendarDays />}
      action={
        bookings.length > 0 ? (
          <div className="flex gap-2">
            <Pill tone="primary" icon={<Clock3 />}>{waiting}</Pill>
            <Pill tone="success" icon={<UserCheck />}>{came}</Pill>
          </div>
        ) : null
      }
    >
      {bookings.length === 0 ? (
        <p className="px-1 pb-1 text-[13.5px] text-sub">Belum ada booking di tanggal ini.</p>
      ) : (
        <div className="-mx-2">
          {bookings.map((b) => {
            const rel = today && isActiveBooking(b) ? relative(b, now) : null
            return (
              <button key={b.id} onClick={() => onOpen(b)} className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left text-[13.5px] transition-colors hover:bg-surface-alt">
                <span className={cn('tabular w-[104px] shrink-0 font-extrabold', !isActiveBooking(b) && 'text-sub')}>
                  {Fmt.time(b.start_at)}–{Fmt.time(b.end_at)}
                </span>
                <span className="w-[104px] shrink-0 truncate font-bold">{b.station_name}</span>
                <span className={cn('min-w-0 flex-1 truncate', (b.status === 'cancelled' || b.status === 'no_show') && 'text-muted line-through')}>
                  <span className="font-semibold">{b.customer_name}</span>
                  <span className="text-sub">
                    {b.phone ? ` · ${b.phone}` : ''}
                    {b.package_name ? ` · ${b.package_name}` : ` · ${Fmt.minutes(b.duration_minutes)}`}
                  </span>
                </span>
                {rel ? <span className={cn('shrink-0 text-[12.5px] font-bold', rel.late ? 'text-warning-dark' : 'text-info')}>{rel.text}</span> : null}
                {b.member_id ? <Pill tone="purple">Member</Pill> : null}
                <Pill tone={bookingTone(b.status)} className="min-w-[96px] justify-center">{bookingStatusLabel[b.status]}</Pill>
              </button>
            )
          })}
        </div>
      )}
    </SectionCard>
  )
}
