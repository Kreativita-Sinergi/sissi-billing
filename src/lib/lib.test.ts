import { describe, expect, it } from 'vitest'
import type { Session } from '@/types/api'
import { liveRemainingSeconds, liveRentalAmount, livePlayedSeconds, syncServerClock } from './clock'
import { buildCsv } from './csv'
import { Fmt } from './format'
import { callText } from './labels'
import { normalizeServerUrl } from './server'

const session = (over: Partial<Session> = {}): Session => ({
  id: 's', number: 'SS-1', station_id: 'st', billing_mode: 'open', status: 'running', customer_name: '', package_name: '',
  price_per_hour: 8000, current_price_per_hour: 8000, active_rate_name: '', member_id: null, min_minutes: 0, rounding_minutes: 1,
  booked_minutes: 0, started_at: '2026-10-28T10:00:00Z', ends_at: null, ended_at: null, paused_at: null, played_seconds: 600,
  remaining_seconds: null, rental_amount: 1400, fnb_amount: 0, total_amount: 1400, note: '', orders: [], server_time: '2026-10-28T10:10:00Z',
  ...over,
})

describe('format', () => {
  it('rupiah & compact', () => {
    expect(Fmt.rupiah(15000)).toBe('Rp15.000')
    expect(Fmt.rupiahCompact(1_800_000)).toBe('Rp1,8jt')
    expect(Fmt.rupiahCompact(850_000)).toBe('Rp850rb')
  })
  it('clock & duration', () => {
    expect(Fmt.clock(3909)).toBe('01:05:09')
    expect(Fmt.duration(8100)).toBe('2 jam 15 mnt')
    expect(Fmt.minutes(45)).toBe('45 mnt')
  })
})

describe('server url', () => {
  it('normalises like the Flutter kasir', () => {
    expect(normalizeServerUrl('192.168.1.5')).toBe('http://192.168.1.5:8080')
    expect(normalizeServerUrl('billing.sissi.id')).toBe('https://billing.sissi.id')
    expect(normalizeServerUrl('http://10.0.0.2')).toBe('http://10.0.0.2:8080')
    expect(normalizeServerUrl('https://x.id:8443/')).toBe('https://x.id:8443')
  })
})

describe('live session clock', () => {
  it('counts from server_time, not the PC clock', () => {
    syncServerClock('2026-10-28T10:10:00Z')
    const now = Date.parse('2026-10-28T10:11:30Z')
    const s = session()
    expect(livePlayedSeconds(s, now)).toBe(690)
    expect(liveRemainingSeconds(session({ billing_mode: 'package', remaining_seconds: 100 }), now)).toBe(10)
    // 2 menit tagih tambahan × Rp8.000/jam = Rp266,67 → dibulatkan ke atas per Rp100.
    expect(liveRentalAmount(s, now)).toBe(1400 + 300)
    expect(livePlayedSeconds(session({ status: 'paused' }), now)).toBe(600)
  })
})

describe('misc', () => {
  it('csv escapes semicolons and quotes', () => {
    expect(buildCsv([['a;b', 'c"d', 1]])).toBe('"a;b";"c""d";1')
  })
  it('call text does not repeat the kind', () => {
    const base = { id: '1', device_id: 'd', station_id: null, station_name: 'TV 02', items: null, package_id: null, package_name: '', actionable: true, status: 'open' as const, handled_by: '', created_at: '', handled_at: null }
    expect(callText({ ...base, kind: 'extend', message: 'Tambah waktu: 1 Jam' })).toBe('Tambah waktu: 1 Jam')
    expect(callText({ ...base, kind: 'help', message: 'Pelanggan memanggil kasir' })).toBe('Minta bantuan: Pelanggan memanggil kasir')
  })
})
