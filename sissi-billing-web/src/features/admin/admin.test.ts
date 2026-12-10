import { describe, expect, it } from 'vitest'
import { addMonths, isoToLocalInput, localInputToIso, validContactWhatsapp, auditDetailText, auditActionLabel, defaultPlan, endOfDayIso, isoToDateInput, paidAtIso, tenantStatus, waLink, waNumber } from './admin'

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

describe('langganan', () => {
  it('status dengan access dari server', () => {
    const base = { days_left: null, trial_expired: false, trial_ends_at: null }
    expect(tenantStatus({ ...base, status: 'active', access: 'subscription_expired', paid_until: '2026-01-01T00:00:00Z' }).label).toBe('Langganan habis')
    expect(tenantStatus({ ...base, status: 'active', access: 'active', paid_until: '2099-12-01T05:00:00Z' }).label).toMatch(/^Aktif · s\.d\. /)
    expect(tenantStatus({ ...base, status: 'suspended', access: 'suspended' })).toEqual({ label: 'Nonaktif', tone: 'danger' })
  })

  it('nama paket & tanggal bayar', () => {
    expect(defaultPlan(1)).toBe('Bulanan')
    expect(defaultPlan(12)).toBe('Tahunan')
    expect(defaultPlan(3)).toBe('3 bulan')
    const now = new Date(2026, 9, 29, 9, 0, 0)
    // Hari ini sebelum jam 12 → tidak boleh di masa depan.
    expect(paidAtIso('2026-10-29', now)).toBe(now.toISOString())
    const past = new Date(paidAtIso('2026-10-20', now)!)
    expect([past.getDate(), past.getHours()]).toEqual([20, 12])
    expect(paidAtIso('20/10/2026', now)).toBeNull()
    const jan31 = addMonths(new Date(2026, 0, 31, 10), 1)
    expect([jan31.getMonth(), jan31.getDate(), jan31.getHours()]).toEqual([1, 28, 10])
    const y = addMonths(new Date(2026, 9, 29), 12)
    expect([y.getFullYear(), y.getMonth(), y.getDate()]).toEqual([2027, 9, 29])
  })
})

describe('log aktivitas', () => {
  it('label aksi & ringkasan detail', () => {
    expect(auditActionLabel('payment.create')).toBe('Catat pembayaran langganan')
    expect(auditActionLabel('aksi.baru')).toBe('aksi.baru')
    expect(auditDetailText({ from: 'trial', to: 'active' })).toBe('trial → aktif')
    expect(auditDetailText({ note_id: 'abc', excerpt: 'Follow up' })).toBe('isi Follow up')
    expect(auditDetailText({ enforce_expiry: { from: false, to: true } })).toBe('blokir habis tidak → ya')
    expect(auditDetailText({ status_from: 'active', status_to: 'trial', payment_id: 'x', amount: 1000 })).toBe('status aktif → trial · nominal Rp1.000')
    expect(auditDetailText({ amount: 150000, months: 1 })).toBe('nominal Rp150.000 · bulan 1')
    expect(auditDetailText(null)).toBe('')
    expect(auditDetailText({})).toBe('')
  })
})

describe('isian waktu & kontak', () => {
  it('datetime-local bolak-balik', () => {
    const iso = localInputToIso('2026-11-02T08:30')!
    expect(isoToLocalInput(iso)).toBe('2026-11-02T08:30')
    expect(localInputToIso('')).toBeNull()
    expect(isoToLocalInput(null)).toBe('')
  })
  it('nomor WhatsApp kontak', () => {
    expect(validContactWhatsapp('')).toBe(true)
    expect(validContactWhatsapp('0812-3456-7890')).toBe(true)
    expect(validContactWhatsapp('+62 812 3456 7890')).toBe(true)
    expect(validContactWhatsapp('0712')).toBe(false)
    expect(validContactWhatsapp('1234567890')).toBe(false)
    expect(validContactWhatsapp('08abc')).toBe(false)
  })
})
