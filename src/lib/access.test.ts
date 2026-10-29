import { describe, expect, it } from 'vitest'
import type { Announcement } from '@/types/api'
import { ANNOUNCEMENT_DISMISS_KEY, dismissAnnouncement, dismissedAnnouncementIds, visibleAnnouncements } from './announcements'
import { resolveContactHref, trialDaysOf, whatsappUrl } from './contact'
import { accessLabel, daysUntil, tenantAccess } from './tenant'

const NOW = Date.parse('2026-10-29T10:00:00Z')
const DAY = 86_400_000
const iso = (ms: number) => new Date(ms).toISOString()

describe('status akses rental', () => {
  it('turunan dari status & tanggal (server lama tanpa access)', () => {
    expect(tenantAccess({ status: 'trial', trial_ends_at: iso(NOW + DAY) }, NOW)).toBe('trial')
    expect(tenantAccess({ status: 'trial', trial_ends_at: null }, NOW)).toBe('trial')
    expect(tenantAccess({ status: 'trial', trial_ends_at: iso(NOW - 1) }, NOW)).toBe('trial_expired')
    expect(tenantAccess({ status: 'trial', trial_ends_at: iso(NOW) }, NOW)).toBe('trial_expired')
    expect(tenantAccess({ status: 'active', trial_ends_at: iso(NOW - DAY) }, NOW)).toBe('active')
    expect(tenantAccess({ status: 'active', trial_ends_at: null, paid_until: iso(NOW + DAY) }, NOW)).toBe('active')
    expect(tenantAccess({ status: 'active', trial_ends_at: null, paid_until: iso(NOW - DAY) }, NOW)).toBe('subscription_expired')
    expect(tenantAccess({ status: 'suspended', trial_ends_at: null, paid_until: iso(NOW + DAY) }, NOW)).toBe('suspended')
    expect(tenantAccess({ status: 'active', trial_ends_at: null, is_platform: true, paid_until: iso(NOW - DAY) }, NOW)).toBe('active')
  })

  it('access dari server diutamakan, tetapi waktu yang lewat tetap dihitung', () => {
    expect(tenantAccess({ status: 'active', trial_ends_at: null, paid_until: null, access: 'subscription_expired' }, NOW)).toBe('subscription_expired')
    // Tenant tersimpan di browser saat masih trial; sekarang sudah lewat.
    expect(tenantAccess({ status: 'trial', trial_ends_at: iso(NOW - DAY), access: 'trial' }, NOW)).toBe('trial_expired')
    expect(tenantAccess({ status: 'active', trial_ends_at: null, paid_until: iso(NOW - DAY), access: 'active' }, NOW)).toBe('subscription_expired')
    expect(tenantAccess({ status: 'trial', trial_ends_at: iso(NOW + DAY), access: 'trial' }, NOW)).toBe('trial')
  })

  it('label & warna', () => {
    expect(accessLabel({ status: 'trial', trial_ends_at: iso(NOW + 9 * DAY - 1000) }, NOW)).toEqual({ access: 'trial', label: 'Trial · 9 hari lagi', tone: 'info' })
    expect(accessLabel({ status: 'trial', trial_ends_at: iso(NOW + 2 * DAY) }, NOW).tone).toBe('warning')
    expect(accessLabel({ status: 'trial', trial_ends_at: null, days_left: 5 }, NOW).label).toBe('Trial · 5 hari lagi')
    expect(accessLabel({ status: 'trial', trial_ends_at: iso(NOW - DAY) }, NOW)).toMatchObject({ label: 'Trial habis', tone: 'warning' })
    expect(accessLabel({ status: 'active', trial_ends_at: null }, NOW)).toMatchObject({ label: 'Aktif', tone: 'success' })
    expect(accessLabel({ status: 'active', trial_ends_at: null, paid_until: '2026-12-01T10:00:00Z' }, NOW).label).toMatch(/^Aktif · s\.d\. 1 Des 2026$/)
    expect(accessLabel({ status: 'active', trial_ends_at: null, paid_until: iso(NOW - DAY) }, NOW)).toMatchObject({ label: 'Langganan habis', tone: 'warning' })
    expect(accessLabel({ status: 'suspended', trial_ends_at: null }, NOW)).toMatchObject({ label: 'Nonaktif', tone: 'danger' })
  })

  it('sisa hari', () => {
    expect(daysUntil(iso(NOW + DAY + 1), NOW)).toBe(2)
    expect(daysUntil(iso(NOW - DAY), NOW)).toBe(0)
    expect(daysUntil(null, NOW)).toBeNull()
  })
})

const ann = (id: string, over: Partial<Announcement> = {}): Announcement => ({
  id, title: `Judul ${id}`, body: '', level: 'info', starts_at: iso(NOW - DAY), ends_at: null, ...over,
})

describe('banner pengumuman', () => {
  it('ditutup diingat per id', () => {
    const mem = new Map<string, string>()
    const storage = { getItem: (k: string) => mem.get(k) ?? null, setItem: (k: string, v: string) => void mem.set(k, v) }
    expect(dismissedAnnouncementIds(storage)).toEqual([])
    expect(dismissAnnouncement('a', storage)).toEqual(['a'])
    expect(dismissAnnouncement('b', storage)).toEqual(['a', 'b'])
    expect(dismissAnnouncement('a', storage)).toEqual(['b', 'a'])
    expect(JSON.parse(mem.get(ANNOUNCEMENT_DISMISS_KEY)!)).toEqual(['b', 'a'])
    const items = [ann('a'), ann('b'), ann('c')]
    expect(visibleAnnouncements(items, dismissedAnnouncementIds(storage), NOW).map((a) => a.id)).toEqual(['c'])
  })

  it('jendela waktu', () => {
    const items = [ann('lalu', { ends_at: iso(NOW - 1) }), ann('nanti', { starts_at: iso(NOW + DAY) }), ann('kini', { ends_at: iso(NOW + DAY) })]
    expect(visibleAnnouncements(items, [], NOW).map((a) => a.id)).toEqual(['kini'])
  })

  it('penyimpanan rusak atau gagal tidak membuat galat', () => {
    const broken = { getItem: () => '{bukan json', setItem: () => { throw new Error('kuota penuh') } }
    expect(dismissedAnnouncementIds(broken)).toEqual([])
    expect(dismissAnnouncement('x', broken)).toEqual(['x'])
    const throwing = { getItem: () => { throw new Error('SecurityError') }, setItem: () => {} }
    expect(dismissedAnnouncementIds(throwing)).toEqual([])
    expect(dismissedAnnouncementIds({ getItem: () => JSON.stringify(['a', 3, null]) })).toEqual(['a'])
    expect(dismissedAnnouncementIds(null)).toEqual([])
    // localStorage sungguhan (jsdom / setup tes).
    localStorage.removeItem(ANNOUNCEMENT_DISMISS_KEY)
    dismissAnnouncement('z')
    expect(dismissedAnnouncementIds()).toEqual(['z'])
  })
})

describe('kontak halaman depan', () => {
  it('urutan sumber tautan', () => {
    expect(whatsappUrl('0812-3456-7890')).toBe('https://wa.me/6281234567890')
    expect(whatsappUrl('+62 812 3456 7890')).toBe('https://wa.me/6281234567890')
    expect(whatsappUrl('12')).toBe('')
    expect(resolveContactHref({ whatsapp_url: 'https://wa.me/628111', contact_whatsapp: '0822' }, '')).toBe('https://wa.me/628111')
    expect(resolveContactHref({ whatsapp_url: '', contact_whatsapp: '081234567890' }, '')).toBe('https://wa.me/6281234567890')
    expect(resolveContactHref({ whatsapp_url: 'javascript:alert(1)', contact_whatsapp: '' }, '')).toBe('')
    expect(resolveContactHref({ contact_email: 'halo@sissi.id' }, 'https://wa.me/62899')).toBe('mailto:halo@sissi.id')
    expect(resolveContactHref(null, 'https://wa.me/62899')).toBe('https://wa.me/62899')
    expect(resolveContactHref(undefined, '')).toBe('')
  })
  it('lama masa coba', () => {
    expect(trialDaysOf(null)).toBe(14)
    expect(trialDaysOf({ trial_days: 30 })).toBe(30)
    expect(trialDaysOf({ trial_days: 0 })).toBe(14)
  })
})
