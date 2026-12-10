import { describe, expect, it } from 'vitest'
import { GUIDE_PDF } from './download'
import { generateQrMatrix, generateQrSvg } from './qrcode'

describe('QR Code SVG generator', () => {
  it('generates a valid version 1–8 square matrix with finder patterns', () => {
    const m = generateQrMatrix('https://billing.sissi.id/p/loka-ps')
    expect(m.length).toBeGreaterThanOrEqual(21)
    expect(m.every((row) => row.length === m.length)).toBe(true)

    // Top-left 7x7 finder pattern outer border must be dark
    for (let i = 0; i < 7; i++) {
      expect(m[0][i]).toBe(true)
      expect(m[6][i]).toBe(true)
      expect(m[i][0]).toBe(true)
      expect(m[i][6]).toBe(true)
    }
    // Center 3x3 finder core must be dark
    expect(m[3][3]).toBe(true)
  })

  it('scales version for longer table QR URLs and outputs crisp SVG', () => {
    const shortMatrix = generateQrMatrix('https://a.id/p/x')
    const longUrl = 'https://billing.sissi.id/q/loka-game-center-jakarta-selatan/TV01'
    const longMatrix = generateQrMatrix(longUrl)
    expect(longMatrix.length).toBeGreaterThan(shortMatrix.length)

    const svg = generateQrSvg(longUrl, 200)
    expect(svg.startsWith('<svg ')).toBe(true)
    expect(svg).toContain('width="200"')
    expect(svg).toContain('<path d="')
    expect(svg.endsWith('</svg>')).toBe(true)
  })
})

describe('Official Guide PDF config', () => {
  it('enables GUIDE_PDF with official url, shortUrl, pages, and size', () => {
    expect(GUIDE_PDF).not.toBeNull()
    expect(GUIDE_PDF?.url).toBe('/panduan-sissi-billing.pdf')
    expect(GUIDE_PDF?.shortUrl).toBe('billing.sissi.id/panduan')
    expect(GUIDE_PDF?.pages).toBeGreaterThanOrEqual(4)
    expect(GUIDE_PDF?.size).toMatch(/\d+\s*(KB|MB)/)
  })
})
