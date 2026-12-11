import { describe, expect, it } from 'vitest'
import { enabledKinds, scopeOf, stationAllowed } from '@/hooks/useStationAccess'
import { monthRange, presets } from '@/features/reports/range'

describe('akses stasiun per kasir & jenis usaha', () => {
  const both = enabledKinds(null)
  it('pemilik selalu semua; kasir mengikuti station_scope', () => {
    expect(scopeOf({ role: 'owner', station_scope: 'pc' })).toBe('all')
    expect(scopeOf({ role: 'kasir', station_scope: 'pc' })).toBe('pc')
    expect(scopeOf({ role: 'kasir' })).toBe('all')
  })
  it('kasir PS hanya melihat PlayStation', () => {
    expect(stationAllowed({ kind: 'console' }, 'console', both)).toBe(true)
    expect(stationAllowed({ kind: 'pc' }, 'console', both)).toBe(false)
    expect(stationAllowed({}, 'pc', both)).toBe(false) // server lama: tanpa kind = PlayStation
  })
  it('jenis usaha yang dimatikan disembunyikan untuk semua', () => {
    const noPc = enabledKinds({ enable_console: true, enable_pc: false })
    expect(stationAllowed({ kind: 'pc' }, 'all', noPc)).toBe(false)
    expect(stationAllowed({ kind: 'console' }, 'all', noPc)).toBe(true)
  })
})

describe('rentang bulan laporan', () => {
  const today = new Date(2026, 2, 15) // 15 Maret 2026
  it('bulan penuh, dipotong sampai hari ini', () => {
    expect(monthRange(2026, 1, today)).toEqual({ from: '2026-02-01', to: '2026-02-28' })
    expect(monthRange(2026, 2, today)).toEqual({ from: '2026-03-01', to: '2026-03-15' })
    expect(monthRange(2026, -1, today)).toEqual({ from: '2025-12-01', to: '2025-12-31' })
  })
  it('preset "Bulan lalu"', () => {
    expect(presets(today).find((p) => p.label === 'Bulan lalu')).toMatchObject({ from: '2026-02-01', to: '2026-02-28' })
  })
})
