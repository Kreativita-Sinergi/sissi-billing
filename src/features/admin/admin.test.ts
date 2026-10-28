import { describe, expect, it } from 'vitest'
import { endOfDayIso, isoToDateInput, tenantStatus, waLink, waNumber } from './admin'

describe('admin sissi', () => {
  it('nomor WhatsApp dari nomor HP Indonesia', () => {
    expect(waNumber('0812-3456-7890')).toBe('6281234567890')
    expect(waNumber('+62 812 3456 7890')).toBe('6281234567890')
    expect(waNumber('812 3456 7890')).toBe('6281234567890')
    expect(waNumber('(0274) 555-123')).toBe('62274555123')
    expect(waNumber('12')).toBeNull()
    expect(waNumber('')).toBeNull()
    const link = waLink('08123456789', 'Budi', 'Rental Budi')
    expect(link?.startsWith('https://wa.me/628123456789?text=')).toBe(true)
    expect(decodeURIComponent(link!.split('text=')[1])).toContain('Halo Budi')
    expect(waLink('-')).toBeNull()
  })

  it('label status rental', () => {
    expect(tenantStatus({ status: 'active', days_left: null, trial_expired: false })).toEqual({ label: 'Aktif', tone: 'success' })
    expect(tenantStatus({ status: 'suspended', days_left: null, trial_expired: false }).label).toBe('Nonaktif')
    expect(tenantStatus({ status: 'trial', days_left: 0, trial_expired: true })).toEqual({ label: 'Trial habis', tone: 'warning' })
    expect(tenantStatus({ status: 'trial', days_left: 9, trial_expired: false })).toEqual({ label: 'Trial · 9 hari lagi', tone: 'info' })
    expect(tenantStatus({ status: 'trial', days_left: 2, trial_expired: false }).tone).toBe('warning')
  })

  it('tanggal akhir trial', () => {
    const iso = endOfDayIso('2026-12-31')!
    const d = new Date(iso)
    expect([d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getMinutes()]).toEqual([2026, 11, 31, 23, 59])
    expect(endOfDayIso('31/12/2026')).toBeNull()
    expect(isoToDateInput(iso)).toBe('2026-12-31')
    expect(isoToDateInput(null)).toBe('')
  })
})
