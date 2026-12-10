import type { Tenant, TenantAccess } from '@/types/api'

const DAY_MS = 86_400_000

/**
 * Sisa hari masa coba. `trial_ends_at` diutamakan karena tenant disimpan di
 * browser dan `days_left` bisa basi; `days_left` dipakai bila tanggalnya kosong.
 */
export function trialDaysLeft(tenant: Pick<Tenant, 'trial_ends_at' | 'days_left'>, now = Date.now()): number | null {
  if (tenant.trial_ends_at) {
    const end = Date.parse(tenant.trial_ends_at)
    if (!Number.isNaN(end)) return Math.max(0, Math.ceil((end - now) / DAY_MS))
  }
  return tenant.days_left == null ? null : Math.max(0, tenant.days_left)
}

export function trialLabel(days: number | null) {
  if (days == null) return 'Masa coba gratis sedang berjalan'
  if (days <= 0) return 'Masa coba gratis berakhir hari ini'
  return `Masa coba gratis: ${days} hari lagi`
}

/** Banner masa coba bisa ditutup, lalu muncul lagi keesokan harinya. */
export const TRIAL_DISMISS_KEY = 'sissi.trial_banner_dismissed'

export function localDayKey(t = new Date()) {
  return `${t.getFullYear()}-${String(t.getMonth() + 1).padStart(2, '0')}-${String(t.getDate()).padStart(2, '0')}`
}

/** Banner langganan/trial habis atau hampir habis (ditutup per hari, terpisah dari banner trial). */
export const ACCESS_DISMISS_KEY = 'sissi.access_banner_dismissed'

export function trialDismissedToday(now = new Date(), key = TRIAL_DISMISS_KEY) {
  try {
    return localStorage.getItem(key) === localDayKey(now)
  } catch {
    return false
  }
}

export function dismissTrialToday(now = new Date(), key = TRIAL_DISMISS_KEY) {
  try {
    localStorage.setItem(key, localDayKey(now))
  } catch {
    // abaikan (mode privat)
  }
}

const SUSPEND_CODES = new Set(['TENANT_SUSPENDED', 'SUSPENDED', 'TRIAL_EXPIRED', 'SUBSCRIPTION_EXPIRED', 'TENANT_INACTIVE'])
const SUSPEND_TEXT = /ditangguhkan|suspend|dibekukan|masa coba.*(habis|berakhir)|langganan.*(habis|berakhir|nonaktif)|rental.*nonaktif/i

/** 403 karena rental ditangguhkan (bukan sekadar "hanya pemilik"). */
export function isSuspendedError(status: number, code: string | undefined, message: string) {
  if (status !== 403) return false
  if (code && SUSPEND_CODES.has(code.toUpperCase())) return true
  return SUSPEND_TEXT.test(message)
}

// ── Status akses (trial / langganan) ─────────────────────────────────────

type AccessFields = Pick<Tenant, 'status' | 'trial_ends_at'> & Partial<Pick<Tenant, 'paid_until' | 'access' | 'is_platform'>>

const passed = (iso: string | null | undefined, now: number) => {
  if (!iso) return false
  const t = Date.parse(iso)
  return !Number.isNaN(t) && t <= now
}

/**
 * Status akses rental, sama dengan aturan server: suspended → `suspended`;
 * trial → `trial_expired` bila `trial_ends_at` lewat; active → `subscription_expired`
 * bila `paid_until` lewat. `access` dari server diutamakan, tetapi tenant yang
 * tersimpan di browser bisa basi, jadi waktu yang sudah lewat tetap dihitung.
 */
export function tenantAccess(t: AccessFields, now = Date.now()): TenantAccess {
  if (t.is_platform) return 'active'
  if (t.status === 'suspended' || t.access === 'suspended') return 'suspended'
  const server = t.access
  if (server === 'trial_expired' || server === 'subscription_expired') return server
  if (t.status === 'trial') return passed(t.trial_ends_at, now) ? 'trial_expired' : 'trial'
  if (passed(t.paid_until, now)) return 'subscription_expired'
  return server ?? 'active'
}

/** Sisa hari (dibulatkan ke atas, min. 0) sampai `iso`; null bila kosong. */
export function daysUntil(iso: string | null | undefined, now = Date.now()): number | null {
  if (!iso) return null
  const t = Date.parse(iso)
  if (Number.isNaN(t)) return null
  return Math.max(0, Math.ceil((t - now) / DAY_MS))
}

export type AccessTone = 'info' | 'warning' | 'success' | 'danger'

const shortDate = new Intl.DateTimeFormat('id-ID', { day: 'numeric', month: 'short', year: 'numeric' })

/** Label & warna status: "Trial · 5 hari lagi", "Trial habis", "Aktif · s.d. 1 Des 2026", "Langganan habis", "Nonaktif". */
export function accessLabel(t: AccessFields & Partial<Pick<Tenant, 'days_left'>>, now = Date.now()): { access: TenantAccess; label: string; tone: AccessTone } {
  const access = tenantAccess(t, now)
  switch (access) {
    case 'suspended':
      return { access, label: 'Nonaktif', tone: 'danger' }
    case 'trial_expired':
      return { access, label: 'Trial habis', tone: 'warning' }
    case 'subscription_expired':
      return { access, label: 'Langganan habis', tone: 'warning' }
    case 'trial': {
      const days = t.trial_ends_at ? daysUntil(t.trial_ends_at, now) : (t.days_left ?? null)
      if (days == null) return { access, label: 'Trial', tone: 'info' }
      return { access, label: `Trial · ${days} hari lagi`, tone: days <= 3 ? 'warning' : 'info' }
    }
    default: {
      const until = t.paid_until ? Date.parse(t.paid_until) : NaN
      return { access, label: Number.isNaN(until) ? 'Aktif' : `Aktif · s.d. ${shortDate.format(until)}`, tone: 'success' }
    }
  }
}
