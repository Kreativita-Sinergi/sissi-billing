import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { api, list } from '@/api/client'
import type { Tone } from '@/components/ui/badges'
import type { AdminTenant, AdminTenantDetail, AdminTenantFilter, AdminTenantList, AdminTenantUpdate } from '@/types/api'

// Halaman Admin Sissi: data semua rental (rute /admin/* di server, khusus
// akun tenant platform yang tercantum di PLATFORM_ADMINS).

export const adminKeys = {
  all: ['admin', 'tenants'] as const,
  list: (search: string, status: AdminTenantFilter) => ['admin', 'tenants', 'list', search, status] as const,
  detail: (id: string) => ['admin', 'tenants', 'detail', id] as const,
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
      return { ...res, users: list(res.users) }
    },
  })

export const updateTenant = (id: string, body: AdminTenantUpdate) => api.patch<AdminTenant>(`/admin/tenants/${id}`, body)

export const STATUS_FILTERS: { value: AdminTenantFilter; label: string; summaryKey: 'total' | 'trial' | 'trial_expired' | 'active' | 'suspended' }[] = [
  { value: '', label: 'Semua', summaryKey: 'total' },
  { value: 'trial', label: 'Trial', summaryKey: 'trial' },
  { value: 'trial_expired', label: 'Trial habis', summaryKey: 'trial_expired' },
  { value: 'active', label: 'Aktif', summaryKey: 'active' },
  { value: 'suspended', label: 'Nonaktif', summaryKey: 'suspended' },
]

/** Label & warna status rental, mis. "Trial · 5 hari lagi" atau "Trial habis". */
export function tenantStatus(t: Pick<AdminTenant, 'status' | 'days_left' | 'trial_expired'>): { label: string; tone: Tone } {
  if (t.status === 'suspended') return { label: 'Nonaktif', tone: 'danger' }
  if (t.status === 'active') return { label: 'Aktif', tone: 'success' }
  if (t.trial_expired) return { label: 'Trial habis', tone: 'warning' }
  const days = t.days_left
  if (days == null) return { label: 'Trial', tone: 'info' }
  return { label: `Trial · ${days} hari lagi`, tone: days <= 3 ? 'warning' : 'info' }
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
