import { describe, expect, it } from 'vitest'
import { CONSOLE_TYPES } from '@/features/catalog/catalog'
import { specsSummary } from '@/features/devices/deviceUtils'
import type { Device } from '@/types/api'
import { deviceNoun, isPcDevice, isPcStation, kindsOf, matchesKind, stationKind } from './stationKind'

describe('jenis stasiun', () => {
  it('server lama tanpa kind dianggap PlayStation', () => {
    expect(stationKind({})).toBe('console')
    expect(isPcStation({})).toBe(false)
    expect(isPcStation({ kind: 'pc' })).toBe(true)
    expect(isPcDevice({})).toBe(false)
    expect(isPcDevice({ kind: 'pc' })).toBe(true)
  })

  it('filter jenis', () => {
    expect(matchesKind({ kind: 'pc' }, 'all')).toBe(true)
    expect(matchesKind({ kind: 'pc' }, 'console')).toBe(false)
    expect(matchesKind({}, 'console')).toBe(true)
  })

  it('rental campuran terdeteksi', () => {
    expect(kindsOf([{}, {}]).mixed).toBe(false)
    expect(kindsOf([{}, { kind: 'pc' }])).toEqual({ console: true, pc: true, mixed: true })
    expect(kindsOf([{ kind: 'pc' }])).toEqual({ console: false, pc: true, mixed: false })
  })

  it('nama perangkat & kelas tarif', () => {
    expect(deviceNoun('pc')).toBe('PC')
    expect(deviceNoun('console')).toBe('TV')
    expect(CONSOLE_TYPES).toContain('PS5')
    expect(CONSOLE_TYPES).toContain('PC Reguler')
  })

  it('ringkasan spesifikasi PC', () => {
    const d = { specs: { hostname: 'PC-01', os: 'Windows 11', cpu: 'Intel i5-12400F', ram_gb: 15.8, gpu: 'RTX 3060', mac: '' } } as Device
    expect(specsSummary(d)).toBe('Intel i5-12400F · 16 GB · RTX 3060')
    expect(specsSummary({} as Device)).toBe('-')
  })
})
