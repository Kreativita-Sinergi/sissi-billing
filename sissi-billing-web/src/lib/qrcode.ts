// Generator QR Code murni (ISO/IEC 18004, mode Byte, tingkat koreksi galat M)
// tanpa dependensi eksternal. Mendukung versi 1–8 (hingga 152 byte UTF-8)
// untuk link publik /p/:slug dan QR meja /q/:slug/:code.

interface VersionSpec {
  version: number
  size: number
  dataCodewords: number
  eccPerBlock: number
  blocks: number
  align: number[]
}

// Tabel ECC level M (ISO/IEC 18004) untuk versi 1..8
const SPECS: VersionSpec[] = [
  { version: 1, size: 21, dataCodewords: 16, eccPerBlock: 10, blocks: 1, align: [] },
  { version: 2, size: 25, dataCodewords: 28, eccPerBlock: 16, blocks: 1, align: [6, 18] },
  { version: 3, size: 29, dataCodewords: 44, eccPerBlock: 26, blocks: 1, align: [6, 22] },
  { version: 4, size: 33, dataCodewords: 64, eccPerBlock: 18, blocks: 2, align: [6, 26] },
  { version: 5, size: 37, dataCodewords: 86, eccPerBlock: 24, blocks: 2, align: [6, 30] },
  { version: 6, size: 41, dataCodewords: 108, eccPerBlock: 16, blocks: 4, align: [6, 34] },
  { version: 7, size: 45, dataCodewords: 124, eccPerBlock: 18, blocks: 4, align: [6, 22, 38] },
  { version: 8, size: 49, dataCodewords: 154, eccPerBlock: 22, blocks: 4, align: [6, 24, 42] },
]

// GF(256) dengan polinomial primitif 0x11d
const GF_EXP = new Uint8Array(512)
const GF_LOG = new Uint8Array(256)
{
  let x = 1
  for (let i = 0; i < 255; i++) {
    GF_EXP[i] = x
    GF_LOG[x] = i
    x <<= 1
    if (x & 0x100) x ^= 0x11d
  }
  for (let i = 255; i < 512; i++) GF_EXP[i] = GF_EXP[i - 255]
}

function gfMul(a: number, b: number): number {
  if (a === 0 || b === 0) return 0
  return GF_EXP[GF_LOG[a] + GF_LOG[b]]
}

function rsGenerator(degree: number): Uint8Array {
  let poly = new Uint8Array([1])
  for (let i = 0; i < degree; i++) {
    const next = new Uint8Array(poly.length + 1)
    for (let j = 0; j < poly.length; j++) {
      next[j] ^= poly[j]
      next[j + 1] ^= gfMul(poly[j], GF_EXP[i])
    }
    poly = next
  }
  return poly
}

function rsRemainder(data: Uint8Array, eccLen: number): Uint8Array {
  const gen = rsGenerator(eccLen)
  const rem = new Uint8Array(eccLen)
  for (let i = 0; i < data.length; i++) {
    const factor = data[i] ^ rem[0]
    rem.copyWithin(0, 1)
    rem[eccLen - 1] = 0
    for (let j = 0; j < eccLen; j++) {
      rem[j] ^= gfMul(gen[j + 1], factor)
    }
  }
  return rem
}

function formatBits(mask: number): number {
  // ECC level M = 00
  const data = (0b00 << 3) | (mask & 7)
  let rem = data << 10
  for (let i = 14; i >= 10; i--) {
    if ((rem >> i) & 1) rem ^= 0x537 << (i - 10)
  }
  return ((data << 10) | rem) ^ 0x5412
}

function versionBits(version: number): number {
  let rem = version << 12
  for (let i = 17; i >= 12; i--) {
    if ((rem >> i) & 1) rem ^= 0x1f25 << (i - 12)
  }
  return (version << 12) | rem
}

function encodeBytes(bytes: Uint8Array): { spec: VersionSpec; codewords: Uint8Array } {
  const needed = bytes.length + 2 // 4-bit mode + 8-bit len + data + 4-bit terminator
  const spec = SPECS.find((s) => s.dataCodewords >= needed) ?? SPECS[SPECS.length - 1]
  const payload = bytes.slice(0, spec.dataCodewords - 2)

  const bits: number[] = []
  const pushBits = (val: number, len: number) => {
    for (let i = len - 1; i >= 0; i--) bits.push((val >> i) & 1)
  }
  pushBits(0b0100, 4) // Byte mode
  pushBits(payload.length, 8)
  for (const b of payload) pushBits(b, 8)
  const capBits = spec.dataCodewords * 8
  pushBits(0, Math.min(4, capBits - bits.length))
  while (bits.length % 8 !== 0) bits.push(0)

  const data = new Uint8Array(spec.dataCodewords)
  for (let i = 0; i < bits.length / 8; i++) {
    let v = 0
    for (let j = 0; j < 8; j++) v = (v << 1) | bits[i * 8 + j]
    data[i] = v
  }
  const pads = [0xec, 0x11]
  let padIdx = 0
  for (let i = bits.length / 8; i < spec.dataCodewords; i++) {
    data[i] = pads[padIdx++ % 2]
  }

  // Split into RS blocks & interleave
  const shortLen = Math.floor(spec.dataCodewords / spec.blocks)
  const longCount = spec.dataCodewords % spec.blocks
  const shortCount = spec.blocks - longCount
  const dataBlocks: Uint8Array[] = []
  const eccBlocks: Uint8Array[] = []
  let offset = 0
  for (let b = 0; b < spec.blocks; b++) {
    const len = b < shortCount ? shortLen : shortLen + 1
    const chunk = data.slice(offset, offset + len)
    offset += len
    dataBlocks.push(chunk)
    eccBlocks.push(rsRemainder(chunk, spec.eccPerBlock))
  }

  const out: number[] = []
  const maxDataLen = shortLen + (longCount > 0 ? 1 : 0)
  for (let i = 0; i < maxDataLen; i++) {
    for (const blk of dataBlocks) if (i < blk.length) out.push(blk[i])
  }
  for (let i = 0; i < spec.eccPerBlock; i++) {
    for (const blk of eccBlocks) out.push(blk[i])
  }
  return { spec, codewords: Uint8Array.from(out) }
}

/** Menghasilkan matriks QR boolean (true = gelap) ukuran N×N. */
export function generateQrMatrix(text: string): boolean[][] {
  const bytes = new TextEncoder().encode(text)
  const { spec, codewords } = encodeBytes(bytes)
  const n = spec.size
  const modules: boolean[][] = Array.from({ length: n }, () => Array<boolean>(n).fill(false))
  const isFunc: boolean[][] = Array.from({ length: n }, () => Array<boolean>(n).fill(false))

  const setFunc = (r: number, c: number, dark: boolean) => {
    if (r < 0 || r >= n || c < 0 || c >= n) return
    modules[r][c] = dark
    isFunc[r][c] = true
  }

  // Finder patterns + separators
  const drawFinder = (tr: number, tc: number) => {
    for (let dr = -1; dr <= 7; dr++) {
      for (let dc = -1; dc <= 7; dc++) {
        const r = tr + dr
        const c = tc + dc
        if (r < 0 || r >= n || c < 0 || c >= n) continue
        const inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6
        const border = dr === 0 || dr === 6 || dc === 0 || dc === 6
        const inner = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4
        setFunc(r, c, inOuter && (border || inner))
      }
    }
  }
  drawFinder(0, 0)
  drawFinder(0, n - 7)
  drawFinder(n - 7, 0)

  // Timing patterns
  for (let i = 8; i < n - 8; i++) {
    setFunc(6, i, i % 2 === 0)
    setFunc(i, 6, i % 2 === 0)
  }

  // Alignment patterns
  for (const ar of spec.align) {
    for (const ac of spec.align) {
      if (isFunc[ar][ac]) continue
      for (let dr = -2; dr <= 2; dr++) {
        for (let dc = -2; dc <= 2; dc++) {
          setFunc(ar + dr, ac + dc, Math.max(Math.abs(dr), Math.abs(dc)) !== 1)
        }
      }
    }
  }

  // Reserve format info + dark module
  for (let i = 0; i < 9; i++) {
    if (i !== 6) {
      isFunc[8][i] = true
      isFunc[i][8] = true
    }
  }
  for (let i = 0; i < 8; i++) {
    isFunc[8][n - 1 - i] = true
    isFunc[n - 1 - i][8] = true
  }
  setFunc(n - 8, 8, true)

  // Version info for version >= 7
  if (spec.version >= 7) {
    const vb = versionBits(spec.version)
    for (let i = 0; i < 18; i++) {
      const bit = ((vb >> i) & 1) === 1
      const a = Math.floor(i / 3)
      const b = n - 11 + (i % 3)
      setFunc(a, b, bit)
      setFunc(b, a, bit)
    }
  }

  // Place data bits zig-zag with mask 0 ((r + c) % 2 === 0)
  const mask = 0
  let bitIdx = 0
  const totalBits = codewords.length * 8
  for (let right = n - 1; right >= 1; right -= 2) {
    if (right === 6) right = 5
    for (let vert = 0; vert < n; vert++) {
      for (let j = 0; j < 2; j++) {
        const c = right - j
        const upward = ((right + 1) & 2) === 0
        const r = upward ? n - 1 - vert : vert
        if (isFunc[r][c]) continue
        let dark = false
        if (bitIdx < totalBits) {
          dark = ((codewords[bitIdx >> 3] >> (7 - (bitIdx & 7))) & 1) === 1
          bitIdx++
        }
        if ((r + c) % 2 === 0) dark = !dark
        modules[r][c] = dark
      }
    }
  }

  // Write format info
  const fb = formatBits(mask)
  for (let i = 0; i <= 5; i++) setFunc(8, i, ((fb >> (14 - i)) & 1) === 1)
  setFunc(8, 7, ((fb >> 8) & 1) === 1)
  setFunc(8, 8, ((fb >> 7) & 1) === 1)
  setFunc(7, 8, ((fb >> 6) & 1) === 1)
  for (let i = 0; i <= 5; i++) setFunc(5 - i, 8, ((fb >> (5 - i)) & 1) === 1)
  for (let i = 0; i < 8; i++) setFunc(8, n - 8 + i, ((fb >> (7 - i)) & 1) === 1)
  for (let i = 0; i < 7; i++) setFunc(n - 1 - i, 8, ((fb >> (14 - i)) & 1) === 1)

  return modules
}

/** Menghasilkan string SVG QR Code siap render / cetak. */
export function generateQrSvg(text: string, size = 180, quietZone = 3): string {
  const m = generateQrMatrix(text)
  const dim = m.length + quietZone * 2
  const parts: string[] = []
  for (let r = 0; r < m.length; r++) {
    for (let c = 0; c < m.length; c++) {
      if (m[r][c]) parts.push(`M${c + quietZone},${r + quietZone}h1v1h-1z`)
    }
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${dim} ${dim}" width="${size}" height="${size}" shape-rendering="crispEdges"><rect width="${dim}" height="${dim}" fill="#ffffff"/><path d="${parts.join('')}" fill="#292E31"/></svg>`
}
