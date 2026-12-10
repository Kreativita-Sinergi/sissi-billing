import type { Announcement } from '@/types/api'

// Pengumuman Sissi untuk rental: banner bisa ditutup, dan yang sudah ditutup
// diingat per id pengumuman di localStorage (tidak muncul lagi di browser ini).

export const ANNOUNCEMENT_DISMISS_KEY = 'sissi.announcements_dismissed'
/** Batas jumlah id yang disimpan supaya localStorage tidak tumbuh terus. */
const MAX_REMEMBERED = 50

export function dismissedAnnouncementIds(storage: Pick<Storage, 'getItem'> | null = safeStorage()): string[] {
  try {
    const raw = storage?.getItem(ANNOUNCEMENT_DISMISS_KEY)
    if (!raw) return []
    const v: unknown = JSON.parse(raw)
    return Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : []
  } catch {
    return []
  }
}

/** Simpan id yang ditutup. Mengembalikan daftar baru (tetap benar walau penyimpanan gagal). */
export function dismissAnnouncement(id: string, storage: Pick<Storage, 'getItem' | 'setItem'> | null = safeStorage()): string[] {
  const next = [...dismissedAnnouncementIds(storage).filter((x) => x !== id), id].slice(-MAX_REMEMBERED)
  try {
    storage?.setItem(ANNOUNCEMENT_DISMISS_KEY, JSON.stringify(next))
  } catch {
    // mode privat / kuota penuh: cukup disembunyikan untuk sesi ini
  }
  return next
}

/** Pengumuman yang masih perlu ditampilkan: belum ditutup dan berada di jendela waktunya. */
export function visibleAnnouncements(items: Announcement[], dismissed: readonly string[], now = Date.now()): Announcement[] {
  const hidden = new Set(dismissed)
  return items.filter((a) => {
    if (hidden.has(a.id)) return false
    const start = Date.parse(a.starts_at)
    if (!Number.isNaN(start) && start > now) return false
    const end = a.ends_at ? Date.parse(a.ends_at) : NaN
    return Number.isNaN(end) || end > now
  })
}

function safeStorage(): Storage | null {
  try {
    return typeof localStorage === 'undefined' ? null : localStorage
  } catch {
    return null
  }
}
