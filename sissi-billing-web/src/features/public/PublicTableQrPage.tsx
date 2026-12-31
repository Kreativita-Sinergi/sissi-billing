import { useQuery } from '@tanstack/react-query'
import axios from 'axios'
import { useMemo, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import markUrl from '@/assets/sissi-icon.svg'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Input, Textarea } from '@/components/ui/input'
import { Segmented } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { useNow } from '@/hooks/useNow'
import { Fmt } from '@/lib/format'
import { apiBase } from '@/lib/server'
import { cn } from '@/lib/utils'
import type { ApiEnvelope, PublicTableData } from '@/types/api'
import { AlertCircle, Bell, BellRing, CheckCircle2, ClockPlus, Coffee, Minus, Plus, ShoppingBag } from 'lucide-react'

const pubHttp = axios.create({ timeout: 15000 })

type Tab = 'fnb' | 'extend' | 'help'

/** Halaman QR Meja `/q/:slug/:code`: cek sisa waktu, pesan F&B, minta tambah waktu, panggil kasir. */
export default function PublicTableQrPage() {
  const { slug = '', code = '' } = useParams()
  const now = useNow(1000)
  const tableQ = useQuery({
    queryKey: ['public', 'table', slug, code],
    queryFn: async () => {
      try {
        const res = await pubHttp.get<ApiEnvelope<PublicTableData>>(
          `${apiBase()}/public/${encodeURIComponent(slug)}/stations/${encodeURIComponent(code)}`,
        )
        if (!res.data.status) throw new Error(res.data.message || 'Gagal memuat')
        return res.data.data
      } catch (e) {
        const msg = axios.isAxiosError(e) ? (e.response?.data as { message?: string } | undefined)?.message || e.message : 'Stasiun tidak ditemukan'
        throw new Error(msg, { cause: e })
      }
    },
    refetchInterval: 15_000,
    retry: false,
  })
  const data = tableQ.data ?? null
  const [tab, setTab] = useState<Tab>('fnb')

  const [cart, setCart] = useState<Record<string, number>>({})
  const [packageId, setPackageId] = useState('')
  const [helpMsg, setHelpMsg] = useState('')
  const [customerName, setCustomerName] = useState('')
  const [sending, setSending] = useState(false)
  const [feedback, setFeedback] = useState<{ ok: boolean; text: string } | null>(null)

  const load = () => tableQ.refetch()

  const liveClock = useMemo(() => {
    const sess = data?.session
    if (!sess) return null
    const drift = Math.max(0, Math.floor((now - Date.parse(sess.server_time)) / 1000))
    const running = sess.status === 'running'
    if (sess.billing_mode === 'package' && sess.remaining_seconds != null) {
      return { label: 'Sisa waktu', seconds: Math.max(0, sess.remaining_seconds - (running ? drift : 0)) }
    }
    return { label: 'Waktu main', seconds: sess.played_seconds + (running ? drift : 0) }
  }, [data, now])

  const entries = useMemo(() => {
    if (!data) return []
    return Object.entries(cart)
      .filter(([, qty]) => qty > 0)
      .flatMap(([id, qty]) => {
        const p = data.products.find((x) => x.id === id)
        return p ? [{ product: p, qty }] : []
      })
  }, [cart, data])

  const cartTotal = entries.reduce((sum, e) => sum + e.product.price * e.qty, 0)
  const cartCount = entries.reduce((sum, e) => sum + e.qty, 0)

  const sendOrder = async (payload: Record<string, unknown>, successText: string) => {
    setSending(true)
    setFeedback(null)
    try {
      const res = await pubHttp.post<ApiEnvelope<unknown>>(
        `${apiBase()}/public/${encodeURIComponent(slug)}/stations/${encodeURIComponent(code)}/order`,
        { ...payload, customer_name: customerName.trim() },
      )
      if (!res.data.status) throw new Error(res.data.message || 'Permintaan gagal')
      setFeedback({ ok: true, text: successText })
      setCart({})
      setHelpMsg('')
      void load()
    } catch (e) {
      const msg = axios.isAxiosError(e) ? (e.response?.data as { message?: string } | undefined)?.message || e.message : 'Permintaan gagal dikirim'
      setFeedback({ ok: false, text: msg })
    } finally {
      setSending(false)
    }
  }

  if (tableQ.isPending) return <LoadingState label="Memuat meja…" className="min-h-dvh" />
  if (tableQ.isError || !data) {
    return (
      <div className="grid min-h-dvh place-items-center bg-page p-4">
        <Card className="max-w-md p-6">
          <ErrorState message={tableQ.error instanceof Error ? tableQ.error.message : 'Meja tidak ditemukan'} onRetry={() => void load()} />
        </Card>
      </div>
    )
  }

  const sess = data.session

  return (
    <div className="min-h-dvh bg-page pb-24">
      <header className="bg-gradient-to-br from-charcoal to-charcoal-deep px-4 pt-5 pb-7 text-white">
        <div className="mx-auto max-w-lg">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <img src={markUrl} alt="" className="size-6" />
              <span className="truncate text-[13px] font-bold text-primary-dark">{data.rental.business_name}</span>
            </div>
            <Link to={`/p/${slug}`} className="text-[12px] font-semibold text-white/75 underline hover:text-white">
              Cek unit & booking
            </Link>
          </div>
          <div className="mt-3 flex items-baseline justify-between gap-3">
            <div>
              <h1 className="text-[24px] font-extrabold">{data.station.name}</h1>
              <p className="text-[13px] text-white/70">{data.station.code} · {data.station.console_type}</p>
            </div>
            <Pill tone={sess ? (sess.status === 'ended' ? 'danger' : 'success') : 'neutral'} dot={sess?.status === 'running'}>
              {sess ? (sess.status === 'paused' ? 'Dijeda' : sess.status === 'ended' ? 'Waktu habis' : 'Sedang main') : 'Kosong'}
            </Pill>
          </div>

          {sess && liveClock ? (
            <div className="mt-4 grid grid-cols-2 gap-3 rounded-2xl bg-white/[0.08] p-4">
              <div>
                <p className="text-[12px] text-white/65">{liveClock.label}</p>
                <p className="tabular text-[26px] font-extrabold text-primary-dark">{Fmt.clock(liveClock.seconds)}</p>
                <p className="text-[11.5px] text-white/65">{sess.billing_mode === 'package' ? sess.package_name : 'Mode Argo'}</p>
              </div>
              <div className="text-right">
                <p className="text-[12px] text-white/65">Tagihan sementara</p>
                <p className="tabular text-[22px] font-bold">{Fmt.rupiah(sess.total_amount)}</p>
                <p className="text-[11.5px] text-white/65">Sewa {Fmt.rupiah(sess.rental_amount)} + F&B {Fmt.rupiah(sess.fnb_amount)}</p>
              </div>
            </div>
          ) : (
            <div className="mt-4 rounded-2xl bg-white/[0.08] p-3.5 text-[13px] text-white/80">
              Belum ada sesi berjalan di meja ini. Hubungi kasir untuk mulai bermain atau pesan menu terlebih dahulu.
            </div>
          )}
        </div>
      </header>

      <main className="mx-auto -mt-3 max-w-lg space-y-4 px-4">
        <Card className="p-3.5">
          <Segmented<Tab>
            value={tab}
            onChange={(t) => (setTab(t), setFeedback(null))}
            className="flex w-full [&>button]:flex-1 [&>button]:justify-center"
            options={[
              { value: 'fnb', label: 'Pesan F&B', icon: <Coffee /> },
              { value: 'extend', label: 'Tambah Waktu', icon: <ClockPlus /> },
              { value: 'help', label: 'Panggil Kasir', icon: <Bell /> },
            ]}
          />
          <div className="mt-3">
            <Input value={customerName} onChange={(e) => setCustomerName(e.target.value)} placeholder="Nama kamu (opsional)" />
          </div>
        </Card>

        {feedback ? (
          <div className={cn('flex items-center gap-2 rounded-2xl px-4 py-3 text-[13.5px] font-semibold', feedback.ok ? 'bg-success-light text-success' : 'bg-danger-light text-danger')}>
            {feedback.ok ? <CheckCircle2 className="size-5 shrink-0" /> : <AlertCircle className="size-5 shrink-0" />}
            <span>{feedback.text}</span>
          </div>
        ) : null}

        {tab === 'fnb' ? (
          <div className="space-y-2.5">
            {data.products.length === 0 ? (
              <Card className="p-6 text-center text-[13.5px] text-sub">Menu makanan & minuman belum tersedia.</Card>
            ) : (
              data.products.map((p) => {
                const qty = cart[p.id] ?? 0
                const soldOut = p.stock != null && p.stock <= 0
                return (
                  <Card key={p.id} className={cn('flex items-center gap-3 p-3.5', soldOut && 'opacity-50')}>
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[14.5px] font-bold">{p.name}</p>
                      <p className="text-[12.5px] text-sub">
                        {Fmt.rupiah(p.price)} · {p.category}
                        {p.stock != null ? ` · stok ${p.stock}` : ''}
                      </p>
                    </div>
                    <div className="flex items-center gap-2">
                      {qty > 0 ? (
                        <button
                          type="button"
                          onClick={() => setCart((c) => ({ ...c, [p.id]: Math.max(0, qty - 1) }))}
                          className="grid size-8 place-items-center rounded-full border border-line-strong bg-white text-ink"
                        >
                          <Minus className="size-4" />
                        </button>
                      ) : null}
                      {qty > 0 ? <span className="tabular w-6 text-center text-[15px] font-bold">{qty}</span> : null}
                      <button
                        type="button"
                        disabled={soldOut || (p.stock != null && qty >= p.stock)}
                        onClick={() => setCart((c) => ({ ...c, [p.id]: qty + 1 }))}
                        className="grid size-8 place-items-center rounded-full bg-primary-dark text-white disabled:opacity-40"
                      >
                        <Plus className="size-4" />
                      </button>
                    </div>
                  </Card>
                )
              })
            )}
          </div>
        ) : tab === 'extend' ? (
          <Card className="space-y-3 p-4">
            <p className="text-[14px] font-bold">Pilih paket tambah waktu</p>
            {data.packages.length === 0 ? (
              <p className="text-[13px] text-sub">Belum ada paket untuk unit ini.</p>
            ) : (
              <div className="grid gap-2">
                {data.packages.map((p) => (
                  <button
                    key={p.id}
                    type="button"
                    onClick={() => setPackageId(p.id)}
                    className={cn(
                      'flex items-center justify-between rounded-xl border p-3 text-left transition-all',
                      packageId === p.id ? 'border-primary bg-sky ring-1 ring-primary' : 'border-line bg-white',
                    )}
                  >
                    <div>
                      <p className="text-[14px] font-bold">{p.name}</p>
                      <p className="text-[12px] text-sub">{Fmt.minutes(p.duration_minutes)}</p>
                    </div>
                    <span className="tabular text-[15px] font-bold text-primary-dark">{Fmt.rupiah(p.price)}</span>
                  </button>
                ))}
              </div>
            )}
            <Button
              size="lg"
              className="w-full"
              disabled={!packageId}
              loading={sending}
              onClick={() => void sendOrder({ kind: 'extend', package_id: packageId }, 'Permintaan tambah waktu dikirim ke kasir!')}
            >
              <ClockPlus /> Minta Tambah Waktu
            </Button>
          </Card>
        ) : (
          <Card className="space-y-3 p-4">
            <p className="text-[14px] font-bold">Butuh bantuan kasir?</p>
            <div className="flex flex-wrap gap-1.5">
              {['Stik bermasalah', 'Minta ganti game', 'Minta bayar di meja', 'AC / TV perlu dicek'].map((quick) => (
                <button
                  key={quick}
                  type="button"
                  onClick={() => setHelpMsg(quick)}
                  className={cn(
                    'rounded-full border px-3 py-1 text-[12.5px] font-semibold',
                    helpMsg === quick ? 'border-primary bg-sky text-primary-dark' : 'border-line-strong bg-white text-sub',
                  )}
                >
                  {quick}
                </button>
              ))}
            </div>
            <Textarea rows={2} value={helpMsg} onChange={(e) => setHelpMsg(e.target.value)} placeholder="Tulis pesan untuk kasir (opsional)…" />
            <Button
              size="lg"
              className="w-full"
              loading={sending}
              onClick={() => void sendOrder({ kind: 'help', message: helpMsg.trim() || 'Panggil kasir' }, 'Panggilan terkirim! Kasir segera menuju mejamu.')}
            >
              <BellRing /> Panggil Kasir Sekarang
            </Button>
          </Card>
        )}
      </main>

      {tab === 'fnb' && cartCount > 0 ? (
        <div className="fixed inset-x-0 bottom-0 z-20 border-t border-line bg-white/95 p-3 backdrop-blur">
          <div className="mx-auto flex max-w-lg items-center gap-3">
            <div className="min-w-0 flex-1">
              <p className="text-[12px] text-sub">{cartCount} item dipilih</p>
              <p className="tabular text-[18px] font-extrabold text-primary-dark">{Fmt.rupiah(cartTotal)}</p>
            </div>
            <Button
              size="lg"
              loading={sending}
              onClick={() =>
                void sendOrder(
                  { kind: 'order', items: entries.map((e) => ({ product_id: e.product.id, qty: e.qty })) },
                  'Pesanan F&B terkirim ke kasir! Menunggu konfirmasi.',
                )
              }
            >
              <ShoppingBag /> Kirim Pesanan
            </Button>
          </div>
        </div>
      ) : null}
    </div>
  )
}
