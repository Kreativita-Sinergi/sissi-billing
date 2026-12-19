import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { confirm } from '@/components/ui/confirm-store'
import { Fmt } from '@/lib/format'
import { toast } from '@/components/ui/toast'
import { queryClient } from '@/lib/queryClient'
import { useRealtime } from '@/store/realtime'
import type { PayInput } from '@/components/PaymentDialog'
import type { BillingMode, Session, Station, Transaction } from '@/types/api'
import { useMonitorUi } from './store'

// Semua aksi sesi dari layar Monitor (padanan SessionActions di Flutter).
// Hasilnya langsung diterapkan ke store realtime tanpa menunggu WebSocket,
// lalu diumumkan lewat toast.

export const sessionKey = (id: string) => [...qk.sessions, id] as const

const invalidateSession = (id: string) => queryClient.invalidateQueries({ queryKey: sessionKey(id) })

async function run(station: Station, call: () => Promise<Station>, title: string, message?: string) {
  const ui = useMonitorUi.getState()
  if (ui.busy[station.id]) return false
  ui.setBusy(station.id, true)
  try {
    const updated = await call()
    useRealtime.getState().apply(updated)
    toast.success(title, message)
    if (station.session) void invalidateSession(station.session.id)
    // Saldo waktu member bisa berubah (dipakai / dikembalikan).
    if (updated.session?.member_id || station.session?.member_id) void queryClient.invalidateQueries({ queryKey: qk.members })
    return true
  } catch (e) {
    toast.error('Gagal', errorMessage(e))
    return false
  } finally {
    useMonitorUi.getState().setBusy(station.id, false)
  }
}

export interface StartInput {
  mode: BillingMode
  packageId?: string
  minutes?: number
  customer?: string
  note?: string
  memberId?: string | null
  /** Main memakai saldo waktu member (minutes = menit diambil, kosong = semua). */
  memberTime?: boolean
}

const sid = (s: Station) => s.session?.id ?? ''

/** Isi pembayaran (checkout / bayar di muka) untuk API. */
const payBody = (i: PayInput) => ({
  payment_method: i.method,
  paid: i.paid,
  discount: i.discount,
  note: '',
  ...(i.memberId ? { member_id: i.memberId } : {}),
  ...(i.redeemPoints && i.redeemPoints > 0 ? { redeem_points: i.redeemPoints } : {}),
})

const startBody = (i: StartInput) => ({
  billing_mode: i.mode,
  ...(i.packageId ? { package_id: i.packageId } : {}),
  ...(i.minutes ? { minutes: i.minutes } : {}),
  ...(i.memberId ? { member_id: i.memberId } : {}),
  ...(i.memberTime ? { use_member_time: true } : {}),
  customer_name: i.customer ?? '',
  note: i.note ?? '',
})

type ExtendInput = { packageId?: string; minutes?: number; memberTime?: boolean }

const extendBody = (i: ExtendInput) =>
  i.memberTime ? { use_member_time: true, minutes: i.minutes ?? 0 } : i.packageId ? { package_id: i.packageId } : { minutes: i.minutes }

/**
 * Aksi yang sekaligus menerima pembayaran (dipanggil dari PaymentDialog):
 * galat dilempar supaya tampil di dialog, transaksi dikembalikan untuk struk.
 */
async function paid(station: Station, call: () => Promise<Station>): Promise<Transaction> {
  const updated = await call()
  useRealtime.getState().apply(updated)
  if (station.session) void invalidateSession(station.session.id)
  void queryClient.invalidateQueries({ queryKey: qk.products })
  if (!updated.transaction) throw new Error('Server belum mendukung bayar di muka. Muat ulang halaman.')
  return updated.transaction
}

export const sessionActions = {
  start: (s: Station, i: StartInput) =>
    run(
      s,
      () =>
        api.post<Station>(`/stations/${s.id}/start`, startBody(i)),
      `${s.name} mulai main`,
      i.memberTime ? 'Saldo waktu member dipakai. Sisanya kembali bila dihentikan lebih awal.' : 'Layar TV sudah terbuka untuk pemain.',
    ),

  /** Bayar di muka lalu mulai (paket / durasi). */
  startPaid: (s: Station, i: StartInput, pay: PayInput) =>
    paid(s, () => api.post<Station>(`/stations/${s.id}/start`, { ...startBody(i), pay: payBody(pay) })),

  extend: (s: Station, i: ExtendInput) =>
    run(s, () => api.post<Station>(`/sessions/${sid(s)}/extend`, extendBody(i)), `Waktu ${s.name} ditambah`),

  /** Tambah waktu dan langsung bayar kekurangannya. */
  extendPaid: (s: Station, i: ExtendInput, pay: PayInput) =>
    paid(s, () => api.post<Station>(`/sessions/${sid(s)}/extend`, { ...extendBody(i), pay: payBody(pay) })),

  /** Lunasi kekurangan sesi tanpa menghentikannya. */
  pay: (s: Station, pay: PayInput) => paid(s, () => api.post<Station>(`/sessions/${sid(s)}/pay`, payBody(pay))),

  pause: (s: Station) => run(s, () => api.post<Station>(`/sessions/${sid(s)}/pause`), `${s.name} dijeda`, 'Timer berhenti sampai dilanjutkan.'),

  resume: (s: Station) => run(s, () => api.post<Station>(`/sessions/${sid(s)}/resume`), `${s.name} lanjut main`),

  async stop(s: Station) {
    const settled = !!s.session?.prepaid && (s.session.amount_due ?? 0) === 0
    const ok = await confirm({
      title: `Stop ${s.name}?`,
      message: settled
        ? 'Sesi ini sudah dibayar di muka. Timer berhenti, layar TV terkunci, dan stasiun langsung kosong. Sisa waktu tidak dikembalikan.'
        : s.session?.member_minutes
          ? 'Timer berhenti dan layar terkunci. Sisa waktu yang belum terpakai kembali ke saldo waktu member, bisa dipakai lain kali.'
          : 'Timer berhenti dan layar TV terkunci. Tagihan dibekukan lalu bisa langsung dibayar.',
      confirmLabel: 'Stop sekarang',
    })
    if (!ok) return false
    return settled
      ? run(s, () => api.post<Station>(`/sessions/${sid(s)}/stop`), `${s.name} selesai`, 'Sudah dibayar di muka, stasiun kosong lagi.')
      : run(s, () => api.post<Station>(`/sessions/${sid(s)}/stop`), `${s.name} dihentikan`, 'Tagihan dibekukan, siap dibayar.')
  },

  async cancel(s: Station) {
    const paidAmount = s.session?.prepaid ? (s.session.paid_amount ?? 0) : 0
    const ok = await confirm({
      title: paidAmount > 0 ? 'Batalkan sesi yang sudah dibayar?' : 'Batalkan sesi tanpa tagihan?',
      message:
        paidAmount > 0
          ? `Pembayaran di muka ikut dibatalkan: kembalikan uang ${Fmt.rupiah(paidAmount)} ke pelanggan (bayar pakai saldo member kembali otomatis). Pesanan F&B dihapus dan stoknya dikembalikan.`
          : 'Dipakai bila salah mulai. Sesi dicatat sebagai batal, pesanan F&B dihapus dan stoknya dikembalikan.',
      confirmLabel: 'Batalkan sesi',
      danger: true,
    })
    if (!ok) return false
    const done = await run(s, () => api.post<Station>(`/sessions/${sid(s)}/cancel`), `Sesi ${s.name} dibatalkan`)
    if (done) {
      void queryClient.invalidateQueries({ queryKey: qk.products })
      if (paidAmount > 0) void queryClient.invalidateQueries({ queryKey: qk.transactions })
    }
    return done
  },

  async move(s: Station, target: Station) {
    const ok = await run(s, () => api.post<Station>(`/sessions/${sid(s)}/move`, { station_id: target.id }), `Pindah ke ${target.name}`)
    if (ok) await useRealtime.getState().refresh()
    return ok
  },

  /** Tambah satu baris pesanan; galat dilempar ke pemanggil. */
  async addOrder(session: Session, productId: string, qty: number) {
    await api.post<Session>(`/sessions/${session.id}/orders`, { product_id: productId, qty })
  },

  async afterOrders(session: Session) {
    void invalidateSession(session.id)
    void queryClient.invalidateQueries({ queryKey: qk.products })
    await useRealtime.getState().refresh()
  },

  async removeOrder(session: Session, orderId: string, label: string) {
    try {
      await api.del<Session>(`/sessions/${session.id}/orders/${orderId}`)
      toast.success('Pesanan dihapus', `${label} · stok dikembalikan.`)
      await sessionActions.afterOrders(session)
      return true
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
      return false
    }
  },

  checkout: (session: Session, i: PayInput) => api.post<Transaction>(`/sessions/${session.id}/checkout`, payBody(i)),

  async power(station: Station, action: 'on' | 'off') {
    try {
      await api.post(`/stations/${station.id}/power`, { action })
      toast.success(`${station.name} ${action === 'on' ? 'dinyalakan' : 'dimatikan'}`, `Perintah daya (${station.iot_provider || 'IoT'}) terkirim.`)
      return true
    } catch (e) {
      toast.error('Kontrol daya gagal', errorMessage(e))
      return false
    }
  },

  async identify(deviceId: string) {
    try {
      await api.post(`/devices/${deviceId}/identify`)
      toast.success('Layar TV sedang menampilkan namanya')
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    }
  },

  async message(deviceId: string, text: string) {
    try {
      await api.post(`/devices/${deviceId}/message`, { text })
      toast.success('Pesan terkirim ke TV')
      return true
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
      return false
    }
  },
}
