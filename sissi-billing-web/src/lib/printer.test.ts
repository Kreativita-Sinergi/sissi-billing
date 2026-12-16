import { afterEach, describe, expect, it, vi } from 'vitest'
import type { Transaction } from '@/types/api'
import { layoutRow, toAscii, toEscPos, toHtml, wrap } from './escpos'
import { connectPrinter, disconnectPrinter, rawbtUrl, sendToPrinter, setPrinterPrefs, usePrinter } from './printer'
import { receiptLines } from './receipt'

const trx = {
  number: 'TRX-1', created_at: '2026-12-16T09:00:00Z', station_name: 'VIP TV 01', customer_name: '', play_seconds: 3600,
  cashier_name: 'Ani', discount: 0, tax: 0, total: 12000, paid: 20000, change_amount: 8000, payment_method: 'cash', status: 'paid', member_name: '',
  items: [{ id: 'i', kind: 'fnb', name: 'Es Teh Manis Jumbo Gelas Besar Dengan Gula <Aren>', qty: 2, price: 6000, subtotal: 12000 }],
} as unknown as Transaction

describe('escpos', () => {
  it('fits every printed line in the paper width', () => {
    for (const [paper, cols] of [[58, 32], [80, 48]] as const) {
      const bytes = toEscPos(receiptLines(trx), paper)
      // eslint-disable-next-line no-control-regex
      const text = String.fromCharCode(...bytes).replace(/\x1b@|\x1b[aEd][\s\S]|\x1d![\s\S]|\x1dVB[\s\S]/g, '')
      expect(Math.max(...text.split('\n').map((l) => l.length))).toBeLessThanOrEqual(cols)
      expect(text).toContain('Rp12.000')
    }
  })

  it('cuts paper only on 80 mm', () => {
    expect([...toEscPos([], 80)].slice(-4)).toEqual([0x1d, 0x56, 0x42, 0])
    expect([...toEscPos([], 58)].slice(-3)).toEqual([0x1b, 0x64, 4])
  })

  it('wraps text and drops long values to the next line', () => {
    expect(wrap('satu dua tiga', 8)).toEqual(['satu dua', 'tiga'])
    expect(wrap('abcdefghij', 4)).toEqual(['abcd', 'efgh', 'ij'])
    expect(layoutRow('Kasir', 'Ani', 12)).toEqual(['Kasir    Ani'])
    expect(layoutRow('Pelanggan', 'Budi', 10)).toEqual(['Pelanggan', '      Budi'])
    expect(toAscii('16 Des · 2× é 🎮')).toBe('16 Des - 2x e ')
  })

  it('escapes html', () => {
    expect(toHtml(receiptLines(trx))).toContain('&lt;Aren&gt;')
  })
})

describe('printer', () => {
  afterEach(() => {
    disconnectPrinter()
    vi.unstubAllGlobals()
  })

  it('builds a RawBT link', () => {
    expect(rawbtUrl(new Uint8Array([72, 105]))).toBe('intent:base64,SGk=#Intent;scheme=rawbt;package=ru.a402d.rawbtprinter;end;')
  })

  it('sends small chunks in order and reconnects a dropped printer', async () => {
    const received: number[] = []
    const sizes: number[] = []
    const connect = vi.fn()
    const server = {
      connected: true, connect, disconnect: vi.fn(),
      getPrimaryServices: async () => [{
        getCharacteristics: async () => [{
          properties: { write: true, writeWithoutResponse: false },
          writeValueWithResponse: async (v: Uint8Array) => { sizes.push(v.length); received.push(...v) },
        }],
      }],
    }
    connect.mockResolvedValue(server)
    const device = Object.assign(new EventTarget(), { id: 'p', name: 'RPP02N', gatt: server })
    vi.stubGlobal('isSecureContext', true)
    vi.stubGlobal('navigator', { userAgent: 'Android', bluetooth: { requestDevice: vi.fn().mockResolvedValue(device) } })
    setPrinterPrefs({ method: 'bluetooth' })
    await connectPrinter()
    expect(usePrinter.getState()).toMatchObject({ connected: true, deviceName: 'RPP02N' })

    device.dispatchEvent(new Event('gattserverdisconnected'))
    expect(usePrinter.getState().connected).toBe(false)
    const a = Uint8Array.from({ length: 45 }, (_, i) => i)
    const b = new Uint8Array([100, 101])
    await Promise.all([sendToPrinter(a), sendToPrinter(b)])
    expect(connect).toHaveBeenCalledTimes(2)
    expect(sizes).toEqual([20, 20, 5, 2])
    expect(received).toEqual([...a, ...b])
  })
})
