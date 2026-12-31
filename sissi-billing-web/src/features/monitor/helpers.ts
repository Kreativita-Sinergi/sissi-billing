import { useEffect, useState } from 'react'
import type { Station, StationStatus } from '@/types/api'

/** Harga durasi bebas: tarif per jam × menit, dibulatkan ke atas per Rp100 (sama dengan server). */
export function priceFor(minutes: number, pricePerHour: number) {
  const raw = Math.ceil((pricePerHour * minutes) / 60)
  return raw % 100 === 0 ? raw : (Math.floor(raw / 100) + 1) * 100
}

export type MonitorFilter = 'all' | 'running' | 'paused' | 'ended' | 'idle'

export const FILTERS: { value: MonitorFilter; label: string }[] = [
  { value: 'all', label: 'Semua' },
  { value: 'running', label: 'Sedang main' },
  { value: 'paused', label: 'Dijeda' },
  { value: 'ended', label: 'Waktu habis' },
  { value: 'idle', label: 'Kosong' },
]

export function matchesFilter(s: Station, f: MonitorFilter) {
  if (f === 'all') return true
  if (f === 'idle') return s.status === 'idle' || s.status === 'maintenance'
  return s.status === f
}

export const hasSpecialRate = (s: Station) => s.active_rate_name !== ''

/**
 * Warna per status (CSS var) — padanan StationVisual di Flutter. `color` untuk
 * garis & bidang, `text` untuk tulisan (kontras cukup di atas putih dan `soft`).
 */
export const statusColor: Record<StationStatus, { color: string; text: string; soft: string }> = {
  idle: { color: 'var(--color-primary)', text: 'var(--color-primary-dark)', soft: 'var(--color-primary-light)' },
  running: { color: 'var(--color-success)', text: 'var(--color-success)', soft: 'var(--color-success-light)' },
  paused: { color: 'var(--color-warning)', text: 'var(--color-warning-dark)', soft: 'var(--color-warning-light)' },
  ended: { color: 'var(--color-danger)', text: 'var(--color-danger)', soft: 'var(--color-danger-light)' },
  maintenance: { color: 'var(--color-muted)', text: 'var(--color-muted)', soft: 'var(--color-surface-alt)' },
}

// ── Mode tampilan (auto / kartu / ringkas), disimpan di PC kasir ini ─────────

export type ViewMode = 'auto' | 'cards' | 'list'
const VIEW_KEY = 'sissi.monitor_view_mode'

export function loadViewMode(): ViewMode {
  try {
    const v = localStorage.getItem(VIEW_KEY)
    return v === 'cards' || v === 'list' ? v : 'auto'
  } catch {
    return 'auto'
  }
}

export function saveViewMode(v: ViewMode) {
  try {
    localStorage.setItem(VIEW_KEY, v)
  } catch {
    // abaikan
  }
}

/** Tinggi jendela; layar pendek (< 820 px) otomatis memakai tampilan Ringkas. */
export function useWindowHeight() {
  const [h, setH] = useState(() => window.innerHeight)
  useEffect(() => {
    const on = () => setH(window.innerHeight)
    window.addEventListener('resize', on)
    return () => window.removeEventListener('resize', on)
  }, [])
  return h
}

export const COMPACT_BELOW = 820

/** Booking berikutnya ditampilkan bila mulai dalam 4 jam ke depan. */
export const bookingSoon = (s: Station, now: number) =>
  s.next_booking != null && Date.parse(s.next_booking.start_at) - now < 4 * 3600_000
