import { useQuery } from '@tanstack/react-query'
import axios from 'axios'
import { useMemo, useState } from 'react'
import { useParams } from 'react-router-dom'
import markUrl from '@/assets/sissi-icon.svg'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Field, Input, Textarea } from '@/components/ui/input'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { Fmt } from '@/lib/format'
import { isPackageOpen, packageWindowLabel } from '@/lib/packageWindow'
import { apiBase } from '@/lib/server'
import { cn } from '@/lib/utils'
import type { ApiEnvelope, Booking, PublicOverview, PublicStationAvailability } from '@/types/api'
import { CalendarCheck, CalendarPlus, CheckCircle2, Phone, RefreshCw } from 'lucide-react'

const pubHttp = axios.create({ timeout: 15000 })

function localInputDefault() {
  const d = new Date(Date.now() + 30 * 60_000)
  d.setMinutes(Math.ceil(d.getMinutes() / 15) * 15, 0, 0)
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`
}

function stationBadge(s: PublicStationAvailability) {
  if (s.status === 'idle') return { label: 'Kosong · Siap Main', tone: 'success' as const }
  if (s.status === 'maintenance') return { label: 'Perawatan', tone: 'neutral' as const }
  if (s.status === 'ended') return { label: 'Selesai · Menunggu Bayar', tone: 'warning' as const }
  const end = s.estimated_end_at ? ` · selesai ~${Fmt.time(s.estimated_end_at)}` : ''
  return { label: `Sedang Main${end}`, tone: 'danger' as const }
}

/** Halaman publik rental `/p/:slug`: ketersediaan unit real-time + form booking mandiri. */
export default function PublicRentalPage() {
  const { slug = '' } = useParams()
  const overviewQ = useQuery({
    queryKey: ['public', 'overview', slug],
    queryFn: async () => {
      try {
        const res = await pubHttp.get<ApiEnvelope<PublicOverview>>(`${apiBase()}/public/${encodeURIComponent(slug)}/overview`)
        if (!res.data.status) throw new Error(res.data.message || 'Gagal memuat')
        return res.data.data
      } catch (e) {
        const msg = axios.isAxiosError(e) ? (e.response?.data as { message?: string } | undefined)?.message || e.message : 'Halaman rental tidak ditemukan'
        throw new Error(msg, { cause: e })
      }
    },
    refetchInterval: 20_000,
    retry: false,
  })
  const data = overviewQ.data ?? null

  const [pickedStationId, setStationId] = useState('')
  const [packageId, setPackageId] = useState('')
  const [duration, setDuration] = useState('60')
  const [startAt, setStartAt] = useState(localInputDefault)
  const [customerName, setCustomerName] = useState('')
  const [phone, setPhone] = useState('')
  const [note, setNote] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [formError, setFormError] = useState<string | null>(null)
  const [booked, setBooked] = useState<Booking | null>(null)

  const stationId = pickedStationId || data?.stations.find((s) => s.status !== 'maintenance')?.id || ''
  const load = () => overviewQ.refetch()

  const selectedStation = useMemo(() => data?.stations.find((s) => s.id === stationId) ?? null, [data, stationId])
  const matchingPackages = useMemo(() => {
    if (!data) return []
    return data.packages.filter((p) => !selectedStation || p.console_type === '' || p.console_type === selectedStation.console_type)
  }, [data, selectedStation])

  const idleCount = (data?.stations ?? []).filter((s) => s.status === 'idle').length
  const totalActive = (data?.stations ?? []).filter((s) => s.status !== 'maintenance').length

  const submitBooking = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!stationId) return setFormError('Pilih stasiun yang ingin dibooking.')
    if (!customerName.trim()) return setFormError('Isi nama pemesan.')
    if (!phone.trim()) return setFormError('Isi nomor HP / WhatsApp.')
    const pkg = matchingPackages.find((p) => p.id === packageId)
    if (pkg && !isPackageOpen(pkg, new Date(startAt).getTime())) return setFormError(`${pkg.name} hanya untuk mulai main ${packageWindowLabel(pkg)}. Geser jam mulai atau pilih durasi bebas.`)
    setSubmitting(true)
    setFormError(null)
    try {
      const res = await pubHttp.post<ApiEnvelope<Booking>>(`${apiBase()}/public/${encodeURIComponent(slug)}/bookings`, {
        station_id: stationId,
        customer_name: customerName.trim(),
        phone: phone.trim(),
        start_at: new Date(startAt).toISOString(),
        duration_minutes: packageId ? 0 : Math.max(15, Number(duration) || 60),
        ...(packageId ? { package_id: packageId } : {}),
        note: note.trim(),
      })
      if (!res.data.status) throw new Error(res.data.message || 'Booking gagal')
      setBooked(res.data.data)
      setNote('')
      void load()
    } catch (err) {
      const msg = axios.isAxiosError(err) ? (err.response?.data as { message?: string } | undefined)?.message || err.message : 'Booking gagal dikirim'
      setFormError(msg)
    } finally {
      setSubmitting(false)
    }
  }

  if (overviewQ.isPending) return <LoadingState label="Memuat ketersediaan rental…" className="min-h-dvh" />
  if (overviewQ.isError || !data) {
    return (
      <div className="grid min-h-dvh place-items-center bg-page p-4">
        <Card className="max-w-md p-6">
          <ErrorState message={overviewQ.error instanceof Error ? overviewQ.error.message : 'Halaman rental tidak ditemukan'} onRetry={() => void load()} />
        </Card>
      </div>
    )
  }

  return (
    <div className="min-h-dvh bg-page pb-12">
      <header className="bg-gradient-to-br from-charcoal to-charcoal-deep px-4 pt-7 pb-10 text-white">
        <div className="mx-auto max-w-5xl">
          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-2.5">
              <img src={markUrl} alt="" className="size-8" />
              <span className="text-[13px] font-bold tracking-wide text-primary-dark uppercase">Sissi Billing</span>
            </div>
            <Pill tone="success" dot>{idleCount} / {totalActive} unit kosong</Pill>
          </div>
          <h1 className="mt-4 text-[26px] font-extrabold tracking-tight sm:text-[32px]">{data.rental.business_name}</h1>
          <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-[13.5px] text-white/75">
            {data.rental.address ? <span>{data.rental.address}</span> : null}
            {data.rental.phone ? (
              <span className="inline-flex items-center gap-1 font-semibold text-white">
                <Phone className="size-3.5 text-primary" /> {data.rental.phone}
              </span>
            ) : null}
          </div>
        </div>
      </header>

      <main className="mx-auto -mt-5 max-w-5xl space-y-6 px-4">
        <section className="grid gap-6 lg:grid-cols-[1.25fr_1fr]">
          <div className="space-y-4">
            <Card className="p-5">
              <div className="mb-3 flex items-center justify-between gap-2">
                <div>
                  <h2 className="text-[17px] font-bold">Ketersediaan Unit Real-Time</h2>
                  <p className="text-[12.5px] text-sub">Diperbarui otomatis · klik unit untuk langsung dipilih di formulir booking.</p>
                </div>
                <Button size="sm" variant="outline" onClick={() => void load()}>
                  <RefreshCw /> Segarkan
                </Button>
              </div>
              {data.stations.length === 0 ? (
                <p className="py-6 text-center text-[13.5px] text-sub">Belum ada unit terdaftar.</p>
              ) : (
                <div className="grid gap-2.5 sm:grid-cols-2">
                  {data.stations.map((s) => {
                    const badge = stationBadge(s)
                    const selected = s.id === stationId
                    return (
                      <button
                        key={s.id}
                        type="button"
                        disabled={s.status === 'maintenance'}
                        onClick={() => setStationId(s.id)}
                        className={cn(
                          'flex flex-col rounded-2xl border p-3.5 text-left transition-all',
                          s.status === 'maintenance' ? 'cursor-not-allowed border-line bg-surface-alt opacity-60' : 'cursor-pointer bg-white hover:border-primary-soft',
                          selected && 'border-primary bg-sky ring-1 ring-primary',
                        )}
                      >
                        <div className="flex items-center justify-between gap-2">
                          <span className="truncate text-[15px] font-bold">{s.name}</span>
                          <span className="rounded-md bg-surface-alt px-2 py-0.5 text-[11px] font-bold text-sub">{s.console_type}</span>
                        </div>
                        <div className="mt-2">
                          <Pill tone={badge.tone} dot={s.status === 'idle'}>{badge.label}</Pill>
                        </div>
                        <p className="mt-2 text-[12.5px] text-sub">
                          <span className="font-bold text-ink">{Fmt.rupiah(s.price_per_hour)}</span>/jam
                          {s.active_rate_name ? ` · ${s.active_rate_name}` : ''}
                        </p>
                      </button>
                    )
                  })}
                </div>
              )}
            </Card>

            {data.packages.length > 0 ? (
              <Card className="p-5">
                <h2 className="mb-3 text-[16px] font-bold">Daftar Paket Main</h2>
                <div className="grid gap-2.5 sm:grid-cols-2">
                  {data.packages.map((p) => (
                    <div key={p.id} className="rounded-xl border border-line bg-surface-alt/60 p-3">
                      <div className="flex items-center justify-between gap-2">
                        <span className="truncate text-[14px] font-bold">{p.name}</span>
                        <span className="tabular text-[14px] font-bold text-primary-dark">{Fmt.rupiah(p.price)}</span>
                      </div>
                      <p className="mt-0.5 text-[12px] text-sub">
                        {Fmt.minutes(p.duration_minutes)} · {p.console_type || 'Semua unit'}
                      </p>
                      {packageWindowLabel(p) ? <p className="mt-0.5 text-[12px] font-semibold text-info">Mulai main {packageWindowLabel(p)}</p> : null}
                      {p.items && p.items.length > 0 ? (
                        <div className="mt-1.5 flex flex-wrap items-center gap-1">
                          <Pill tone="purple" className="text-[11px]">Kombo</Pill>
                          <span className="text-[11.5px] text-sub">{p.items.map((it) => `${it.qty}× ${it.product_name}`).join(', ')}</span>
                        </div>
                      ) : null}
                    </div>
                  ))}
                </div>
              </Card>
            ) : null}

            {data.products.length > 0 ? (
              <Card className="p-5">
                <h2 className="mb-3 text-[16px] font-bold">Menu Makanan & Minuman</h2>
                <div className="grid gap-2 sm:grid-cols-2">
                  {data.products.map((p) => (
                    <div key={p.id} className="flex items-center justify-between gap-2 rounded-xl border border-line bg-white px-3 py-2 text-[13.5px]">
                      <div className="min-w-0">
                        <p className="truncate font-semibold">{p.name}</p>
                        <p className="text-[11.5px] text-muted">{p.category}</p>
                      </div>
                      <span className="tabular shrink-0 font-bold text-primary-dark">{Fmt.rupiah(p.price)}</span>
                    </div>
                  ))}
                </div>
              </Card>
            ) : null}
          </div>

          <Card className="h-fit p-5 lg:sticky lg:top-6">
            <div className="mb-4 flex items-center gap-2.5">
              <span className="grid size-10 place-items-center rounded-xl bg-sky text-primary [&_svg]:size-5">
                <CalendarPlus />
              </span>
              <div>
                <h2 className="text-[17px] font-bold">Booking Mandiri</h2>
                <p className="text-[12.5px] text-sub">Pesan jadwal main sebelum datang ke lokasi.</p>
              </div>
            </div>

            {booked ? (
              <div className="space-y-3 rounded-2xl bg-success-light p-4 text-success">
                <div className="flex items-center gap-2 text-[15px] font-bold">
                  <CheckCircle2 className="size-5" /> Booking berhasil dicatat!
                </div>
                <p className="text-[13px] text-ink">
                  <b>{booked.customer_name}</b> · {booked.station_name} · {Fmt.dateTime(booked.start_at)} ({Fmt.minutes(booked.duration_minutes)}).
                </p>
                <p className="text-[12px] text-sub">Harap datang tepat waktu agar reservasi tidak dilepas otomatis.</p>
                <Button size="sm" variant="outline" onClick={() => setBooked(null)}>Buat booking lain</Button>
              </div>
            ) : (
              <form className="space-y-3.5" onSubmit={(e) => void submitBooking(e)}>
                <Field label="Pilih unit">
                  <select
                    value={stationId}
                    onChange={(e) => {
                      setStationId(e.target.value)
                      setPackageId('')
                    }}
                    className="h-10 w-full rounded-xl border border-line-strong bg-white px-3 text-[14px] font-semibold outline-none focus:border-primary"
                  >
                    <option value="">— Pilih stasiun —</option>
                    {data.stations
                      .filter((s) => s.status !== 'maintenance')
                      .map((s) => (
                        <option key={s.id} value={s.id}>
                          {s.name} ({s.console_type}) · {Fmt.rupiah(s.price_per_hour)}/jam
                        </option>
                      ))}
                  </select>
                </Field>
                <Field label="Nama pemesan">
                  <Input value={customerName} onChange={(e) => setCustomerName(e.target.value)} placeholder="mis. Raka Pratama" required />
                </Field>
                <Field label="Nomor WhatsApp / HP">
                  <Input value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="0812…" inputMode="tel" required />
                </Field>
                <Field label="Tanggal & jam mulai">
                  <Input type="datetime-local" value={startAt} onChange={(e) => setStartAt(e.target.value)} required />
                </Field>
                {matchingPackages.length > 0 ? (
                  <Field label="Paket (opsional)">
                    <select
                      value={packageId}
                      onChange={(e) => setPackageId(e.target.value)}
                      className="h-10 w-full rounded-xl border border-line-strong bg-white px-3 text-[14px] font-semibold outline-none focus:border-primary"
                    >
                      <option value="">Durasi bebas (tarif per jam)</option>
                      {matchingPackages.map((p) => (
                        <option key={p.id} value={p.id}>
                          {p.name} ({Fmt.minutes(p.duration_minutes)}) · {Fmt.rupiah(p.price)}{packageWindowLabel(p) ? ` · ${packageWindowLabel(p)}` : ''}
                        </option>
                      ))}
                    </select>
                  </Field>
                ) : null}
                {!packageId ? (
                  <Field label="Durasi main (menit)">
                    <div className="flex flex-wrap gap-1.5">
                      {[60, 120, 180, 240].map((m) => (
                        <button
                          key={m}
                          type="button"
                          onClick={() => setDuration(String(m))}
                          className={cn(
                            'rounded-full border px-3 py-1 text-[12.5px] font-semibold',
                            Number(duration) === m ? 'border-primary bg-sky text-primary-dark' : 'border-line-strong bg-white text-sub',
                          )}
                        >
                          {Fmt.minutes(m)}
                        </button>
                      ))}
                    </div>
                  </Field>
                ) : null}
                <Field label="Catatan (opsional)">
                  <Textarea rows={2} value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. 2 stik, request game FIFA" />
                </Field>
                {formError ? <p className="text-[13px] font-semibold text-danger">{formError}</p> : null}
                <Button type="submit" size="lg" className="w-full" loading={submitting}>
                  <CalendarCheck /> Kirim Permintaan Booking
                </Button>
              </form>
            )}
          </Card>
        </section>
      </main>
    </div>
  )
}
