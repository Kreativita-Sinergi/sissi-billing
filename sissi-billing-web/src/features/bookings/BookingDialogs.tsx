import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useStationAccess } from '@/hooks/useStationAccess'
import { AlertTriangle, CalendarCheck2, CalendarDays, CalendarPlus, Clock3, Info, Package, Play, UserRoundSearch, UserRoundX } from 'lucide-react'
import { useRef, useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, packagesFor, usePackages, useSettings } from '@/api/hooks'
import { MemberPicker } from '@/components/MemberPicker'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { toast } from '@/components/ui/toast'
import { useNow } from '@/hooks/useNow'
import { liveRemainingSeconds, isPackage, serverNow } from '@/lib/clock'
import { Fmt } from '@/lib/format'
import { isPackageOpen, packageWindowLabel } from '@/lib/packageWindow'
import { cn } from '@/lib/utils'
import { sortStations, useRealtime } from '@/store/realtime'
import type { Booking, Station } from '@/types/api'
import { bookingStatusLabel, bookingTone, DURATION_CHOICES, findOverlap, isActiveBooking, nextSlot } from './booking-utils'
import { ConsoleChip, DateButton, FieldGroup, TimeSelect } from './controls'
import { bookingApi, useBookingsOn } from './queries'

export interface BookingFormProps {
  open: boolean
  onOpenChange: (o: boolean) => void
  /** Ubah booking ini; kosong = booking baru. */
  booking?: Booking | null
  /** Isian awal dari slot yang diklik di jadwal. */
  stationId?: string | null
  start?: Date | null
}

// Isi dialog hanya dirender saat terbuka → isian selalu segar tanpa useEffect.
export function BookingFormDialog(props: BookingFormProps) {
  return props.open ? <BookingFormBody {...props} /> : null
}

/** Akhir perkiraan sesi yang sedang berjalan (argo dianggap +30 menit, sama dengan jadwal). */
function sessionEnd(st: Station | undefined, now: number) {
  const s = st?.session
  if (!s) return null
  if (isPackage(s)) return now + (liveRemainingSeconds(s, now) ?? 0) * 1000
  return now + 30 * 60000
}

function BookingFormBody({ onOpenChange, booking, stationId, start: initialStart }: BookingFormProps) {
  const qc = useQueryClient()
  const stationsMap = useRealtime((s) => s.stations)
  const access = useStationAccess()
  const stations = sortStations(stationsMap).filter((s) => s.is_active && access.allows(s))
  const { data: allPackages = [] } = usePackages()
  const [station, setStation] = useState<string | null>(booking?.station_id ?? stationId ?? null)
  const [member, setMember] = useState<string | null>(booking?.member_id ?? null)
  const [pkg, setPkg] = useState<string | null>(booking?.package_id ?? null)
  const [minutes, setMinutes] = useState(booking?.duration_minutes ?? 120)
  const [start, setStart] = useState<Date>(() => (booking ? new Date(booking.start_at) : (initialStart ?? nextSlot(serverNow()))))
  const [name, setName] = useState(booking?.customer_name ?? '')
  const [phone, setPhone] = useState(booking?.phone ?? '')
  const [note, setNote] = useState(booking?.note ?? '')
  const [error, setError] = useState<string | null>(null)
  const [pickMember, setPickMember] = useState(false)
  const noticeRef = useRef<HTMLDivElement>(null)
  const now = useNow(30_000)

  const st = station ? stationsMap[station] : undefined
  // Paket bergantung jenis konsol, jadi baru ditampilkan setelah stasiun dipilih.
  const packages = st ? packagesFor(allPackages, st.console_type).filter((p) => p.id === pkg || isPackageOpen(p, start.getTime())) : []
  const picked = packages.find((p) => p.id === pkg)
  const closedPkg = picked && !isPackageOpen(picked, start.getTime()) ? picked : undefined
  const end = new Date(start.getTime() + minutes * 60000)
  const dayBookings = useBookingsOn(start).data ?? []
  const clash = station ? findOverlap(dayBookings, station, start, minutes, booking?.id) : undefined
  const busyUntil = sessionEnd(st, now)
  const sessionClash = busyUntil != null && start.getTime() < busyUntil
  const past = end.getTime() < now

  const save = useMutation({
    mutationFn: () =>
      bookingApi.save(booking?.id, {
        station_id: station!,
        member_id: member ?? undefined,
        customer_name: name.trim(),
        phone: phone.trim(),
        start_at: start.toISOString(),
        duration_minutes: minutes,
        package_id: pkg ?? undefined,
        note: note.trim(),
      }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: qk.bookings })
      toast.success(booking ? 'Booking diperbarui' : 'Booking dibuat')
      onOpenChange(false)
    },
    onError: (e) => {
      setError(errorMessage(e))
      requestAnimationFrame(() => noticeRef.current?.scrollIntoView({ behavior: 'smooth', block: 'nearest' }))
    },
  })

  const edit = <T,>(set: (v: T) => void) => (v: T) => {
    setError(null)
    set(v)
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={booking ? 'Ubah booking' : 'Booking baru'}
      subtitle={booking ? `${booking.customer_name} · dibuat oleh ${booking.created_by}` : 'Pesan stasiun untuk pelanggan. Slot dikunci sampai jam mulai + masa tunggu.'}
      icon={<CalendarPlus />}
      width={640}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          <Button loading={save.isPending} disabled={!station} onClick={() => save.mutate()}>
            <CalendarCheck2 /> Simpan booking
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        <FieldGroup label="Stasiun">
          <div className="flex flex-wrap gap-2">
            {stations.map((s) => (
              <Chip
                key={s.id}
                selected={station === s.id}
                onClick={() => {
                  setError(null)
                  setStation(s.id)
                  setPkg(null)
                }}
              >
                {s.name} · {s.console_type}
              </Chip>
            ))}
          </div>
        </FieldGroup>

        <div className="grid grid-cols-[1fr_auto] gap-3">
          <FieldGroup label="Tanggal">
            <DateButton
              value={start}
              onChange={edit(setStart)}
              min={new Date(now - 86400000)}
              max={new Date(now + 90 * 86400000)}
              className="flex h-11 w-full min-w-[280px] items-center gap-2.5 rounded-xl border border-line-strong bg-white px-3.5 text-left text-[14.5px] font-bold hover:border-primary"
            >
              <CalendarDays className="size-[18px] text-primary" />
              {Fmt.dayLong(start)}
            </DateButton>
          </FieldGroup>
          <FieldGroup label="Jam mulai">
            <TimeSelect value={start} onChange={edit(setStart)} />
          </FieldGroup>
        </div>

        <FieldGroup label="Durasi" hint="Pilih paket supaya harga terkunci saat check-in, atau durasi saja.">
          <div className="flex flex-wrap gap-2">
            {DURATION_CHOICES.map((m) => (
              <Chip
                key={m}
                selected={pkg == null && minutes === m}
                onClick={() => {
                  setError(null)
                  setPkg(null)
                  setMinutes(m)
                }}
              >
                {Fmt.minutes(m)}
              </Chip>
            ))}
            {packages.map((p) => (
              <Chip
                key={p.id}
                selected={pkg === p.id}
                onClick={() => {
                  setError(null)
                  setPkg(p.id)
                  setMinutes(p.duration_minutes)
                }}
              >
                <Package className={pkg === p.id ? 'text-white' : 'text-primary'} />
                {p.name} · {Fmt.rupiahCompact(p.price)}
              </Chip>
            ))}
            {!st ? <span className="self-center text-[12.5px] text-muted">Pilih stasiun untuk melihat paket.</span> : null}
          </div>
        </FieldGroup>

        <div ref={noticeRef} className="space-y-2">
          <div className="flex items-center gap-3 rounded-xl bg-peach px-4 py-3.5">
            <Clock3 className="size-5 shrink-0 text-primary" />
            <p className="text-[14px] font-extrabold">
              {st?.name ?? 'Pilih stasiun'} · {Fmt.dayShort(start)} {Fmt.time(start)}–{Fmt.time(end)} <span className="font-semibold text-sub">({Fmt.minutes(minutes)})</span>
            </p>
          </div>
          {error ? (
            <Notice tone="danger" icon={<AlertTriangle />}>{error}</Notice>
          ) : clash ? (
            <Notice tone="danger" icon={<AlertTriangle />}>
              Bentrok dengan booking <b>{clash.customer_name}</b> {Fmt.time(clash.start_at)}–{Fmt.time(clash.end_at)} di {clash.station_name}. Geser jam atau pilih stasiun lain.
            </Notice>
          ) : closedPkg ? (
            <Notice tone="danger" icon={<AlertTriangle />}>
              <b>{closedPkg.name}</b> hanya untuk mulai main {packageWindowLabel(closedPkg)}. Geser jam atau pilih durasi lain.
            </Notice>
          ) : past ? (
            <Notice tone="warning" icon={<AlertTriangle />}>Waktu booking sudah lewat.</Notice>
          ) : sessionClash && st ? (
            <Notice tone="warning" icon={<Info />}>
              {st.name} sedang dipakai {st.session?.customer_name || 'pelanggan'}
              {st.session && isPackage(st.session) ? ` sampai sekitar ${Fmt.time(new Date(busyUntil!))}` : ' (argo, tanpa batas waktu)'}. Check-in baru bisa setelah sesinya selesai.
            </Notice>
          ) : null}
        </div>

        <FieldGroup label="Member (opsional)" hint="Booking atas nama member — nanti bisa bayar pakai saldo.">
          {member || pickMember ? (
            <MemberPicker
              value={member}
              onChange={(m) => {
                setError(null)
                setMember(m?.id ?? null)
                if (m) {
                  setName(m.name)
                  if (m.phone) setPhone(m.phone)
                }
              }}
            />
          ) : (
            <button
              type="button"
              onClick={() => setPickMember(true)}
              className="flex h-11 w-full items-center gap-2 rounded-xl border border-dashed border-line-strong px-3.5 text-[13.5px] font-bold text-sub transition-colors hover:border-primary hover:text-primary-dark"
            >
              <UserRoundSearch className="size-[18px]" /> Pilih member…
            </button>
          )}
        </FieldGroup>

        <div className="grid grid-cols-2 gap-3">
          <Field label="Nama pemesan">
            <Input value={name} onChange={(e) => edit(setName)(e.target.value)} placeholder="Nama pelanggan" />
          </Field>
          <Field label="No. HP">
            <Input value={phone} onChange={(e) => edit(setPhone)(e.target.value)} inputMode="tel" placeholder="08…" />
          </Field>
        </div>
        <Field label="Catatan">
          <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. ulang tahun, 4 stik" />
        </Field>

      </div>
    </Dialog>
  )
}

function Notice({ tone, icon, children }: { tone: 'danger' | 'warning'; icon: React.ReactNode; children: React.ReactNode }) {
  return (
    <div className={cn('flex items-start gap-2.5 rounded-xl px-4 py-3 text-[13.5px] font-semibold [&_svg]:mt-0.5 [&_svg]:size-4 [&_svg]:shrink-0', tone === 'danger' ? 'bg-danger-light text-danger' : 'bg-warning-light text-warning-dark')}>
      {icon}
      <span>{children}</span>
    </div>
  )
}

// ---------------------------------------------------------------------------

export function BookingDetailDialog(props: { booking: Booking | null; onClose: () => void; onEdit: (b: Booking) => void }) {
  return props.booking ? <BookingDetailBody booking={props.booking} onClose={props.onClose} onEdit={props.onEdit} /> : null
}

function BookingDetailBody({ booking: b, onClose, onEdit }: { booking: Booking; onClose: () => void; onEdit: (b: Booking) => void }) {
  const qc = useQueryClient()
  const station = useRealtime((s) => s.stations[b.station_id])
  const hold = useSettings().data?.booking_hold_minutes
  const now = useNow(15_000)
  const active = isActiveBooking(b)
  const stationBusy = !!station?.session
  const minutesToStart = Math.trunc((Date.parse(b.start_at) - now) / 60000)

  const done = (msg: string) => {
    void qc.invalidateQueries({ queryKey: qk.bookings })
    toast.success(msg)
    onClose()
  }
  const fail = (title: string) => (e: unknown) => toast.error(title, errorMessage(e))

  const cancel = useMutation({ mutationFn: () => bookingApi.cancel(b.id), onSuccess: () => done(`Booking ${b.customer_name} dibatalkan`), onError: fail('Gagal') })
  const noShow = useMutation({ mutationFn: () => bookingApi.noShow(b.id), onSuccess: () => done(`${b.customer_name} ditandai tidak datang`), onError: fail('Gagal') })
  const checkIn = useMutation({
    mutationFn: () => api.post<Station>(`/bookings/${b.id}/checkin`),
    onSuccess: (st) => {
      useRealtime.getState().apply(st)
      void useRealtime.getState().refresh()
      void qc.invalidateQueries({ queryKey: qk.bookings })
      toast.success(`${b.customer_name} mulai main di ${st.name}`, 'Layar TV sudah terbuka.')
      onClose()
    },
    onError: fail('Gagal check-in'),
  })

  const rows: [string, React.ReactNode][] = [
    ['Durasi', b.package_name ? `${b.package_name} (${Fmt.minutes(b.duration_minutes)})` : Fmt.minutes(b.duration_minutes)],
    ...(b.phone ? ([['No. HP', b.phone]] as [string, string][]) : []),
    ...(b.member_id ? ([['Member', 'Ya — bisa bayar pakai saldo']] as [string, string][]) : []),
    ...(b.note ? ([['Catatan', b.note]] as [string, string][]) : []),
    ['Dibuat oleh', `${b.created_by} · ${Fmt.dateTime(b.created_at)}`],
  ]

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={b.customer_name}
      subtitle={`${b.station_name} · ${Fmt.dayShort(b.start_at)} ${Fmt.time(b.start_at)}–${Fmt.time(b.end_at)}`}
      icon={<CalendarDays />}
      tone={b.status === 'checked_in' ? 'success' : b.status === 'booked' ? 'primary' : 'info'}
      width={520}
      actions={
        active ? (
          <>
            <Button
              variant="danger-soft"
              loading={cancel.isPending}
              onClick={async () => {
                if (await confirm({ title: 'Batalkan booking?', message: `Slot ${b.station_name} jadi kosong lagi.`, danger: true, confirmLabel: 'Batalkan' })) cancel.mutate()
              }}
            >
              Batalkan
            </Button>
            <Button variant="outline" onClick={() => onEdit(b)}>Ubah</Button>
            <Button className="flex-[1.6]" disabled={stationBusy} loading={checkIn.isPending} onClick={() => checkIn.mutate()}>
              <Play /> {stationBusy ? 'Stasiun masih dipakai' : 'Check-in & mulai'}
            </Button>
          </>
        ) : (
          <Button variant="outline" onClick={onClose}>Tutup</Button>
        )
      }
    >
      <div className="space-y-4 pb-2">
        <div className="flex flex-wrap items-center gap-2">
          <Pill tone={bookingTone(b.status)}>{bookingStatusLabel[b.status]}</Pill>
          {active ? (
            <Pill tone={minutesToStart > 0 ? 'info' : 'warning'} dot={minutesToStart <= 0}>
              {minutesToStart > 0 ? `Mulai ${Fmt.minutes(minutesToStart)} lagi` : `Terlambat ${Fmt.minutes(-minutesToStart)}`}
            </Pill>
          ) : null}
          {b.member_id ? <Pill tone="purple">Member</Pill> : null}
          {station ? <ConsoleChip type={station.console_type} /> : null}
        </div>

        <div className="rounded-xl border border-line">
          {rows.map(([k, v]) => (
            <div key={k} className="flex gap-3 border-b border-line px-4 py-2.5 text-[13.5px] last:border-0">
              <span className="w-[110px] shrink-0 text-sub">{k}</span>
              <span className="min-w-0 flex-1 font-bold break-words">{v}</span>
            </div>
          ))}
        </div>

        {active && stationBusy && station?.session ? (
          <Notice tone="warning" icon={<Info />}>
            {station.name} masih dipakai {station.session.customer_name || 'pelanggan lain'}. Selesaikan atau pindahkan sesinya dulu sebelum check-in.
          </Notice>
        ) : null}

        {active ? (
          <div className="flex items-center justify-between gap-3">
            <p className="flex items-center gap-1.5 text-[12.5px] text-muted">
              <Info className="size-3.5" />
              {hold ? `Dilepas otomatis bila belum datang ${Fmt.minutes(hold)} setelah jam mulai.` : 'Booking yang tidak datang otomatis dilepas setelah masa tunggu.'}
            </p>
            {minutesToStart < 0 ? (
              <Button variant="ghost" size="sm" loading={noShow.isPending} onClick={() => noShow.mutate()}>
                <UserRoundX /> Tandai tidak datang
              </Button>
            ) : null}
          </div>
        ) : null}
      </div>
    </Dialog>
  )
}
