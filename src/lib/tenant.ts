import type { Tenant } from '@/types/api'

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

export function trialDismissedToday(now = new Date()) {
  try {
    return localStorage.getItem(TRIAL_DISMISS_KEY) === localDayKey(now)
  } catch {
    return false
  }
}

export function dismissTrialToday(now = new Date()) {
  try {
    localStorage.setItem(TRIAL_DISMISS_KEY, localDayKey(now))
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
