import { describe, expect, it } from 'vitest'
import { liveDue } from '@/lib/clock'
import type { RentalPackage, Session } from '@/types/api'
import { dueLines, packageLines } from './billLines'

const session = (over: Partial<Session> = {}): Session => ({
  id: 's1',
  number: 'SS-1',
  station_id: 'st1',
  billing_mode: 'package',
  status: 'running',
  customer_name: '',
  package_name: 'Paket 1 Jam',
  price_per_hour: 8000,
  current_price_per_hour: 8000,
  active_rate_name: '',
  member_id: null,
  min_minutes: 0,
  rounding_minutes: 1,
  booked_minutes: 90,
  started_at: '2026-12-19T10:00:00Z',
  ends_at: null,
  ended_at: null,
  paused_at: null,
  played_seconds: 600,
  remaining_seconds: 4800,
  rental_amount: 12000,
  fnb_amount: 24000,
  total_amount: 36000,
  note: '',
  orders: [
    { id: 'o1', product_id: 'p1', product_name: 'Indomie', price: 8000, qty: 2, subtotal: 16000, paid: true, created_at: '' },
    { id: 'o2', product_id: 'p2', product_name: 'Es Teh', price: 4000, qty: 2, subtotal: 8000, created_at: '' },
  ],
  server_time: '2026-12-19T10:10:00Z',
  ...over,
})

describe('bayar di muka', () => {
  it('only bills what is still unpaid', () => {
    const s = session({ prepaid: true, rental_paid: 8000, paid_amount: 24000, amount_due: 12000 })
    const lines = dueLines(s)
    expect(lines.map((l) => [l.label, l.amount])).toEqual([
      ['Sewa · tambahan waktu', 4000],
      ['2× Es Teh', 8000],
    ])
    expect(liveDue(s)).toBe(12000)
  })

  it('a fully paid session owes nothing', () => {
    const s = session({ prepaid: true, rental_paid: 12000, amount_due: 0, orders: [] })
    expect(dueLines(s)).toEqual([])
    expect(liveDue(s)).toBe(0)
  })

  it('ordinary sessions still owe the whole bill', () => {
    expect(liveDue(session())).toBe(36000)
  })

  it('lists combo items at Rp0 under the package price', () => {
    const p = { id: 'k', name: 'Kombo', duration_minutes: 120, price: 25000, items: [{ product_id: 'p1', product_name: 'Indomie', qty: 1 }] } as RentalPackage
    expect(packageLines(p).map((l) => l.amount)).toEqual([25000, 0])
  })
})
