import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { api, http, list } from '@/api/client'
import type { Tone } from '@/components/ui/badges'
import { accessLabel } from '@/lib/tenant'
import type {
  AdminAnnouncement,
  AdminDashboard,
  AdminTenant,
  AdminTenantDetail,
  AdminTenantFilter,
  AdminTenantList,
  AdminTenantSummary,
  AdminTenantUpdate,
  AnnouncementInput,
  ApiEnvelope,
  AuditEntry,
  AuditFilter,
  PlatformSettings,
  PlatformSettingsInput,
  SubscriptionPayment,
  SubscriptionPaymentInput,
  TeamMember,
  TempPasswordResult,
  TenantNote,
  User,
} from '@/types/api'

// Halaman Admin Sissi: data semua rental (rute /admin/* di server, khusus
// akun aktif di tenant platform tim Sissi).

export const adminKeys = {
  root: ['admin'] as const,
  all: ['admin', 'tenants'] as const,
  list: (search: string, status: AdminTenantFilter) => ['admin', 'tenants', 'list', search, status] as const,
  detail: (id: string) => ['admin', 'tenants', 'detail', id] as const,
  payments: (id: string) => ['admin', 'tenants', 'payments', id] as const,
  notes: (id: string) => ['admin', 'tenants', 'notes', id] as const,
  dashboard: ['admin', 'dashboard'] as const,
  announcements: ['admin', 'announcements'] as const,
  settings: ['admin', 'settings'] as const,
  team: ['admin', 'team'] as const,
  audit: (f: AuditFilter) => ['admin', 'audit', f] as const,
  auditAll: ['admin', 'audit'] as const,
}

export const useAdminTenants = (search: string, status: AdminTenantFilter) =>
  useQuery({
    queryKey: adminKeys.list(search, status),
    queryFn: async () => {
      const res = await api.get<AdminTenantList>('/admin/tenants', { search: search || undefined, status: status || undefined })
      return { ...res, items: list(res.items) }
    },
    placeholderData: keepPreviousData,
    refetchInterval: 60_000,
  })

export const useAdminTenant = (id: string) =>
  useQuery({
    queryKey: adminKeys.detail(id),
    queryFn: async () => {
      const res = await api.get<AdminTenantDetail>(`/admin/tenants/${id}`)
      return { ...res, users: list(res.users), stations: list(res.stations), devices: list(res.devices) }
    },
    refetchInterval: 60_000,
  })

export const useAdminDashboard = () =>
  useQuery({
    queryKey: adminKeys.dashboard,
    queryFn: async () => {
      const res = await api.get<AdminDashboard>('/admin/dashboard')
      return { ...res, signups: list(res.signups), expiring: list(res.expiring), recent: list(res.recent) }
    },
    refetchInterval: 60_000,
  })

export const updateTenant = (id: string, body: AdminTenantUpdate) => api.patch<AdminTenant>(`/admin/tenants/${id}`, body)

// ── Langganan ─────────────────────────────────────────────────────────────
export const useTenantPayments = (id: string) =>
  useQuery({ queryKey: adminKeys.payments(id), queryFn: async () => list(await api.get<SubscriptionPayment[] | null>(`/admin/tenants/${id}/payments`)) })
export const recordPayment = (id: string, body: SubscriptionPaymentInput) =>
  api.post<{ payment: SubscriptionPayment; tenant: AdminTenant }>(`/admin/tenants/${id}/payments`, body)
export const deletePayment = (id: string, paymentId: string) => api.del<{ tenant: AdminTenant }>(`/admin/tenants/${id}/payments/${paymentId}`)

// ── Bantuan pemilik ───────────────────────────────────────────────────────
export const resetTenantUserPassword = (id: string, userId: string) => api.post<TempPasswordResult<User>>(`/admin/tenants/${id}/users/${userId}/reset-password`)
export const setTenantUserActive = (id: string, userId: string, isActive: boolean) => api.patch<User>(`/admin/tenants/${id}/users/${userId}`, { is_active: isActive })
export const useTenantNotes = (id: string) =>
  useQuery({ queryKey: adminKeys.notes(id), queryFn: async () => list(await api.get<TenantNote[] | null>(`/admin/tenants/${id}/notes`)) })
export const addTenantNote = (id: string, body: string) => api.post<TenantNote>(`/admin/tenants/${id}/notes`, { body })
export const deleteTenantNote = (id: string, noteId: string) => api.del(`/admin/tenants/${id}/notes/${noteId}`)

// ── Pengumuman ────────────────────────────────────────────────────────────
export const useAdminAnnouncements = () =>
  useQuery({ queryKey: adminKeys.announcements, queryFn: async () => list(await api.get<AdminAnnouncement[] | null>('/admin/announcements')) })
export const createAnnouncement = (body: AnnouncementInput) => api.post<AdminAnnouncement>('/admin/announcements', body)
export const updateAnnouncement = (id: string, body: AnnouncementInput) => api.put<AdminAnnouncement>(`/admin/announcements/${id}`, body)
export const deleteAnnouncement = (id: string) => api.del(`/admin/announcements/${id}`)

// ── Pengaturan platform ───────────────────────────────────────────────────
export const usePlatformSettings = () => useQuery({ queryKey: adminKeys.settings, queryFn: () => api.get<PlatformSettings>('/admin/settings') })
export const savePlatformSettings = (body: PlatformSettingsInput) => api.put<PlatformSettings>('/admin/settings', body)

// ── Tim admin ─────────────────────────────────────────────────────────────
export const useTeam = () => useQuery({ queryKey: adminKeys.team, queryFn: async () => list(await api.get<TeamMember[] | null>('/admin/team')) })
export const createTeamMember = (body: { name: string; username: string }) => api.post<TempPasswordResult<TeamMember>>('/admin/team', body)
export const setTeamMemberActive = (id: string, isActive: boolean) => api.patch<TeamMember>(`/admin/team/${id}`, { is_active: isActive })
export const resetTeamMemberPassword = (id: string) => api.post<TempPasswordResult<TeamMember>>(`/admin/team/${id}/reset-password`)
export const deleteTeamMember = (id: string) => api.del(`/admin/team/${id}`)

// ── Log aktivitas ─────────────────────────────────────────────────────────
export const useAuditLog = (f: AuditFilter, enabled = true) =>
  useQuery({
    queryKey: adminKeys.audit(f),
    queryFn: async () => {
      const params = Object.fromEntries(Object.entries(f).filter(([, v]) => v !== '' && v != null))
      const { data } = await http.get<ApiEnvelope<AuditEntry[] | null>>('/admin/audit', { params })
      const limit = f.limit ?? 20
      const pagination = data.pagination ?? { page: f.page ?? 1, limit, total: list(data.data).length }
      const totalPages = pagination.total_pages ?? Math.max(1, Math.ceil(pagination.total / Math.max(1, pagination.limit)))
      return { items: list(data.data), pagination: { ...pagination, total_pages: totalPages } }
    },
    placeholderData: keepPreviousData,
    enabled,
  })

export const AUDIT_ACTIONS: { value: string; label: string }[] = [
  { value: 'tenant.status', label: 'Ubah status rental' },
  { value: 'tenant.trial', label: 'Ubah masa trial' },
  { value: 'tenant.rename', label: 'Ganti nama rental' },
  { value: 'payment.create', label: 'Catat pembayaran langganan' },
  { value: 'payment.delete', label: 'Hapus pembayaran langganan' },
  { value: 'user.reset_password', label: 'Reset password pengguna rental' },
  { value: 'user.activate', label: 'Aktifkan akun rental' },
  { value: 'user.deactivate', label: 'Nonaktifkan akun rental' },
  { value: 'note.create', label: 'Tambah catatan internal' },
  { value: 'note.delete', label: 'Hapus catatan internal' },
  { value: 'announcement.create', label: 'Buat pengumuman' },
  { value: 'announcement.update', label: 'Ubah pengumuman' },
  { value: 'announcement.delete', label: 'Hapus pengumuman' },
  { value: 'settings.update', label: 'Ubah pengaturan platform' },
  { value: 'admin.create', label: 'Tambah Admin Sissi' },
  { value: 'admin.activate', label: 'Aktifkan Admin Sissi' },
  { value: 'admin.deactivate', label: 'Nonaktifkan Admin Sissi' },
  { value: 'admin.reset_password', label: 'Reset password Admin Sissi' },
  { value: 'admin.delete', label: 'Hapus Admin Sissi' },
]

const ACTION_LABEL = new Map(AUDIT_ACTIONS.map((a) => [a.value, a.label]))
export const auditActionLabel = (action: string) => ACTION_LABEL.get(action) ?? action

type SummaryKey = keyof AdminTenantSummary

export const STATUS_FILTERS: { value: AdminTenantFilter; label: string; summaryKey?: SummaryKey }[] = [
  { value: '', label: 'Semua', summaryKey: 'total' },
  { value: 'trial', label: 'Trial', summaryKey: 'trial' },
  { value: 'trial_expired', label: 'Trial habis', summaryKey: 'trial_expired' },
  { value: 'active', label: 'Aktif', summaryKey: 'active' },
  { value: 'subscription_expired', label: 'Langganan habis', summaryKey: 'subscription_expired' },
  { value: 'suspended', label: 'Nonaktif', summaryKey: 'suspended' },
  { value: 'expiring', label: 'Akan habis ≤ 7 hari' },
]

export const isStatusFilter = (v: string | null): v is AdminTenantFilter => STATUS_FILTERS.some((f) => f.value === v)

/** Label & warna status rental, mis. "Trial · 5 hari lagi", "Aktif · s.d. 1 Des 2026", "Langganan habis". */
export function tenantStatus(
  t: Pick<AdminTenant, 'status' | 'days_left' | 'trial_expired'> & Partial<Pick<AdminTenant, 'trial_ends_at' | 'paid_until' | 'access'>>,
  now = Date.now(),
): { label: string; tone: Tone } {
  // Server lama tanpa `access`: trial_expired dari server tetap dihormati.
  const access = t.access ?? (t.status === 'trial' && t.trial_expired ? 'trial_expired' : undefined)
  const { label, tone } = accessLabel({ status: t.status, trial_ends_at: t.trial_ends_at ?? null, paid_until: t.paid_until, access, days_left: t.days_left }, now)
  return { label, tone }
}

export const PAYMENT_METHODS = [
  { value: 'transfer', label: 'Transfer' },
  { value: 'qris', label: 'QRIS' },
  { value: 'cash', label: 'Tunai' },
] as const

export const paymentMethodLabel = (m: string) => PAYMENT_METHODS.find((x) => x.value === m)?.label ?? m

/** Nama paket bawaan dari jumlah bulan (sama dengan server). */
export function defaultPlan(months: number) {
  if (months === 1) return 'Bulanan'
  if (months === 12) return 'Tahunan'
  return `${months} bulan`
}

/** Tambah N bulan; tanggal yang tidak ada di bulan tujuan dipotong ke akhir bulan (31 Jan + 1 = 28/29 Feb). */
export function addMonths(d: Date, months: number): Date {
  const out = new Date(d.getTime())
  const day = out.getDate()
  out.setDate(1)
  out.setMonth(out.getMonth() + months)
  const last = new Date(out.getFullYear(), out.getMonth() + 1, 0).getDate()
  out.setDate(Math.min(day, last))
  return out
}

/** "YYYY-MM-DD" (lokal) → jam 12 siang hari itu (RFC3339), tidak melewati sekarang. */
export function paidAtIso(date: string, now = new Date()): string | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date)
  if (!m) return null
  const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]), 12, 0, 0)
  if (Number.isNaN(d.getTime())) return null
  return (d > now ? now : d).toISOString()
}

/** Nomor HP Indonesia → 62812… (null bila bukan nomor yang wajar). */
export function waNumber(phone: string): string | null {
  let digits = phone.replace(/\D/g, '')
  if (digits.startsWith('0')) digits = `62${digits.slice(1)}`
  else if (digits.startsWith('8')) digits = `62${digits}`
  if (!/^\d{9,15}$/.test(digits)) return null
  return digits
}

/** Tautan WhatsApp ke pemilik rental, dengan sapaan awal. */
export function waLink(phone: string, ownerName = '', tenantName = ''): string | null {
  const n = waNumber(phone)
  if (!n) return null
  const who = ownerName.trim() ? ` ${ownerName.trim()}` : ''
  const rental = tenantName.trim() ? ` untuk ${tenantName.trim()}` : ''
  const text = `Halo${who}, saya dari tim Sissi Billing. Terima kasih sudah mencoba Sissi Billing${rental}`
  return `https://wa.me/${n}?text=${encodeURIComponent(text)}`
}

/** "YYYY-MM-DD" (tanggal lokal) → akhir hari itu dalam RFC3339. */
export function endOfDayIso(date: string): string | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date)
  if (!m) return null
  const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]), 23, 59, 59)
  return Number.isNaN(d.getTime()) ? null : d.toISOString()
}

/** Tanggal lokal "YYYY-MM-DD" dari ISO (untuk isian tanggal). */
export function isoToDateInput(iso: string | null): string {
  if (!iso) return ''
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return ''
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
}

const DETAIL_LABELS: Record<string, string> = {
  from: 'dari', to: 'jadi', amount: 'nominal', months: 'bulan', plan: 'paket', method: 'metode', paid_at: 'dibayar',
  paid_until: 'berlaku s.d.', username: 'username', name: 'nama', title: 'judul', level: 'level', body: 'isi', excerpt: 'isi',
  changes: 'perubahan', role: 'peran', extend_days: 'tambah hari', starts_at: 'mulai', ends_at: 'selesai', is_active: 'aktif',
  status: 'status', trial_days: 'lama trial', contact_whatsapp: 'WhatsApp', contact_email: 'email', pricing_note: 'catatan harga',
  show_pricing: 'tampilkan harga', enforce_expiry: 'blokir habis', title_from: 'judul lama', tenant: 'rental',
}

/** Kunci yang tidak perlu ditampilkan (id internal, dan rental yang sudah tampil di kolom sendiri). */
const HIDDEN_DETAIL = (k: string) => k.endsWith('_id') || k === 'tenant'

const STATUS_WORD: Record<string, string> = { trial: 'trial', active: 'aktif', suspended: 'nonaktif' }

const fmtDetailValue = (k: string, v: unknown): string => {
  if (v == null || v === '') return '-'
  if (typeof v === 'number') return k === 'amount' ? new Intl.NumberFormat('id-ID', { style: 'currency', currency: 'IDR', maximumFractionDigits: 0 }).format(v).replace(/\s/g, '') : String(v)
  if (typeof v === 'boolean') return v ? 'ya' : 'tidak'
  if (typeof v === 'string') {
    if (/^\d{4}-\d{2}-\d{2}T/.test(v)) {
      const d = new Date(v)
      if (!Number.isNaN(d.getTime())) return new Intl.DateTimeFormat('id-ID', { day: 'numeric', month: 'short', year: 'numeric' }).format(d)
    }
    if ((k === 'from' || k === 'to' || k === 'status') && STATUS_WORD[v]) return STATUS_WORD[v]
    return v.length > 80 ? `${v.slice(0, 77)}…` : v
  }
  if (Array.isArray(v)) return v.map((x) => fmtDetailValue(k, x)).join(', ')
  if (typeof v === 'object') {
    const o = v as Record<string, unknown>
    if ('from' in o || 'to' in o) return `${fmtDetailValue(k, o.from)} → ${fmtDetailValue(k, o.to)}`
  }
  return JSON.stringify(v)
}

/**
 * Ringkasan satu baris isi `detail` log, mis. "trial → aktif", "nominal Rp150.000 · bulan 1",
 * atau "blokir habis tidak → ya". Pasangan `x_from`/`x_to` digabung jadi "x a → b"; id internal disembunyikan.
 */
export function auditDetailText(detail: Record<string, unknown> | null | undefined): string {
  if (!detail || typeof detail !== 'object') return ''
  const parts: string[] = []
  const keys = Object.keys(detail).filter((k) => !HIDDEN_DETAIL(k))
  if ('from' in detail || 'to' in detail) parts.push(`${fmtDetailValue('from', detail.from)} → ${fmtDetailValue('to', detail.to)}`)
  const done = new Set(['from', 'to'])
  for (const k of keys) {
    if (done.has(k)) continue
    const pair = /^(.*)_(from|to)$/.exec(k)
    if (pair && k !== 'title_from') {
      const base = pair[1]
      done.add(`${base}_from`).add(`${base}_to`)
      const label = base === 'status' ? 'status' : base === 'paid_until' ? 'berlaku s.d.' : (DETAIL_LABELS[base] ?? base)
      parts.push(`${label} ${fmtDetailValue(base, detail[`${base}_from`])} → ${fmtDetailValue(base, detail[`${base}_to`])}`)
      continue
    }
    done.add(k)
    const v = detail[k]
    parts.push(`${DETAIL_LABELS[k] ?? k} ${fmtDetailValue(k, v)}`)
  }
  return parts.join(' · ')
}

const pad2 = (n: number) => String(n).padStart(2, '0')

/** ISO → nilai `<input type="datetime-local">` (jam lokal). */
export function isoToLocalInput(iso: string | null | undefined): string {
  if (!iso) return ''
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return ''
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}T${pad2(d.getHours())}:${pad2(d.getMinutes())}`
}

/** Nilai `datetime-local` → RFC3339 (null bila kosong/tidak valid). */
export function localInputToIso(v: string): string | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/.exec(v)
  if (!m) return null
  const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]), Number(m[4]), Number(m[5]))
  return Number.isNaN(d.getTime()) ? null : d.toISOString()
}

export const ANNOUNCEMENT_STATE: Record<string, { label: string; tone: Tone }> = {
  active: { label: 'Tayang', tone: 'success' },
  scheduled: { label: 'Terjadwal', tone: 'info' },
  ended: { label: 'Selesai', tone: 'neutral' },
  inactive: { label: 'Nonaktif', tone: 'neutral' },
}

export const ANNOUNCEMENT_LEVELS = [
  { value: 'info', label: 'Info' },
  { value: 'warning', label: 'Peringatan' },
  { value: 'danger', label: 'Penting' },
] as const

/** Nomor WhatsApp kontak: kosong atau 08…/62…/+62… dengan 9–15 angka. */
export function validContactWhatsapp(v: string): boolean {
  const s = v.trim()
  if (!s) return true
  if (!/^\+?[\d\s.-]+$/.test(s)) return false
  const digits = s.replace(/\D/g, '')
  return (digits.startsWith('08') || digits.startsWith('62')) && digits.length >= 9 && digits.length <= 15
}
