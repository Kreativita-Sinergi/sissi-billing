import { describe, expect, it } from 'vitest'
import { isPackageOpen, packageWindowLabel } from './packageWindow'

const at = (iso: string) => Date.parse(`${iso}:00+07:00`)
const pagi = { available_days: [1, 2, 3, 4, 5], available_start: 510, available_end: 690, utc_offset_minutes: 420 }
const malam = { available_days: [5], available_start: 1320, available_end: 120, utc_offset_minutes: 420 }

describe('package window', () => {
  it('limits the start time in the rental timezone', () => {
    // 2026-12-14 = Senin
    expect(isPackageOpen(pagi, at('2026-12-14T08:29'))).toBe(false)
    expect(isPackageOpen(pagi, at('2026-12-14T08:30'))).toBe(true)
    expect(isPackageOpen(pagi, at('2026-12-18T11:29'))).toBe(true)
    expect(isPackageOpen(pagi, at('2026-12-18T11:30'))).toBe(false)
    expect(isPackageOpen(pagi, at('2026-12-19T09:00'))).toBe(false)
  })

  it('handles windows that cross midnight', () => {
    expect(isPackageOpen(malam, at('2026-12-18T23:00'))).toBe(true)
    expect(isPackageOpen(malam, at('2026-12-19T01:59'))).toBe(true)
    expect(isPackageOpen(malam, at('2026-12-18T01:00'))).toBe(false)
  })

  it('treats packages without a window as always available', () => {
    expect(isPackageOpen({}, at('2026-12-19T03:00'))).toBe(true)
    expect(packageWindowLabel({})).toBe('')
  })

  it('labels days and hours', () => {
    expect(packageWindowLabel(pagi)).toBe('Senin–Jumat 08.30–11.30')
    expect(packageWindowLabel({ available_days: [7, 6] })).toBe('Sabtu, Minggu')
  })
})
