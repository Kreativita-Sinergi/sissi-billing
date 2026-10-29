// Kontak penjualan Sissi Kreatif Teknologi untuk harga langganan. Utamanya dari
// pengaturan platform (`GET /public/config`, diatur di Admin Sissi); bila
// server tidak menjawab, pakai `VITE_CONTACT_URL` saat build (mis.
// https://wa.me/62812xxxx atau mailto:…). Kosong = tombol "Hubungi kami"
// tidak ditampilkan sebagai tautan.

import type { PublicConfig } from '@/types/api'

export function contactHref(): string {
  return (import.meta.env.VITE_CONTACT_URL ?? '').trim()
}

/** Nomor WhatsApp 08…/62…/+62… → https://wa.me/62…; '' bila tidak wajar. */
export function whatsappUrl(phone: string | null | undefined): string {
  let digits = (phone ?? '').replace(/\D/g, '')
  if (digits.startsWith('0')) digits = `62${digits.slice(1)}`
  else if (digits.startsWith('8')) digits = `62${digits}`
  return /^62\d{7,13}$/.test(digits) ? `https://wa.me/${digits}` : ''
}

/**
 * Tautan "Hubungi kami": whatsapp_url dari server → nomor WhatsApp → email →
 * VITE_CONTACT_URL. Hanya http(s)/mailto yang diterima.
 */
export function resolveContactHref(config: Partial<PublicConfig> | null | undefined, fallback = contactHref()): string {
  const fromServer = (config?.whatsapp_url ?? '').trim()
  if (/^https:\/\/(wa\.me|api\.whatsapp\.com)\//.test(fromServer)) return fromServer
  const wa = whatsappUrl(config?.contact_whatsapp)
  if (wa) return wa
  const email = (config?.contact_email ?? '').trim()
  if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return `mailto:${email}`
  return /^(https?:|mailto:)/i.test(fallback) ? fallback : ''
}

export const DEFAULT_TRIAL_DAYS = 14

/** Lama masa coba untuk teks halaman depan (14 bila server tidak menjawab). */
export function trialDaysOf(config: Partial<PublicConfig> | null | undefined): number {
  const d = config?.trial_days
  return typeof d === 'number' && Number.isInteger(d) && d > 0 && d <= 365 ? d : DEFAULT_TRIAL_DAYS
}
