// Isi struk sebagai daftar baris, lalu diubah ke HTML (dialog cetak browser)
// atau ESC/POS (printer thermal lewat Bluetooth / RawBT).

export type PaperWidth = 58 | 80

export type ReceiptLine =
  | { kind: 'text'; text: string; center?: boolean; bold?: boolean; big?: boolean }
  | { kind: 'row'; left: string; right: string; bold?: boolean }
  | { kind: 'hr' }
  | { kind: 'gap' }

/** Jumlah karakter font standar per baris. */
export const columnsFor = (paper: PaperWidth) => (paper === 58 ? 32 : 48)

/** Printer thermal murah hanya pasti punya ASCII. */
export function toAscii(s: string) {
  return s
    .normalize('NFKD')
    .replace(/[·•–—]/g, '-')
    .replace(/×/g, 'x')
    .replace(/[‘’]/g, "'")
    .replace(/[“”]/g, '"')
    .replace(/\s/g, ' ')
    .replace(/[^\x20-\x7e]/g, '')
}

/** Potong per kata; kata yang lebih panjang dari baris dipotong paksa. */
export function wrap(text: string, width: number): string[] {
  const out: string[] = []
  let line = ''
  for (let word of text.split(' ').filter(Boolean)) {
    if (line && line.length + 1 + word.length > width) {
      out.push(line)
      line = ''
    }
    while (word.length > width) {
      out.push(word.slice(0, width))
      word = word.slice(width)
    }
    line = line ? `${line} ${word}` : word
  }
  if (line) out.push(line)
  return out
}

/** Kiri & kanan satu baris bila muat; bila tidak, nilai turun ke baris baru. */
export function layoutRow(left: string, right: string, width: number): string[] {
  if (left.length + 1 + right.length <= width) return [left + right.padStart(width - left.length)]
  return [...wrap(left, width), ...wrap(right, width).map((l) => l.padStart(width))]
}

export function toEscPos(lines: ReceiptLine[], paper: PaperWidth): Uint8Array<ArrayBuffer> {
  const cols = columnsFor(paper)
  const bytes: number[] = [0x1b, 0x40]
  const print = (s: string) => {
    for (const c of s) bytes.push(c.charCodeAt(0))
    bytes.push(0x0a)
  }
  for (const l of lines) {
    if (l.kind === 'hr') print('-'.repeat(cols))
    else if (l.kind === 'gap') print('')
    else {
      const big = l.kind === 'text' && l.big
      bytes.push(0x1b, 0x61, l.kind === 'text' && l.center ? 1 : 0)
      bytes.push(0x1b, 0x45, l.bold ? 1 : 0)
      bytes.push(0x1d, 0x21, big ? 0x11 : 0)
      const rows = l.kind === 'text' ? wrap(toAscii(l.text), big ? cols / 2 : cols) : layoutRow(toAscii(l.left), toAscii(l.right), cols)
      rows.forEach(print)
      bytes.push(0x1d, 0x21, 0, 0x1b, 0x45, 0, 0x1b, 0x61, 0)
    }
  }
  bytes.push(0x1b, 0x64, 4)
  // Printer 58 mm umumnya tanpa pemotong; perintah potong bisa tercetak sebagai huruf acak.
  if (paper === 80) bytes.push(0x1d, 0x56, 0x42, 0)
  return new Uint8Array(bytes)
}

const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!)

export function toHtml(lines: ReceiptLine[]) {
  return lines
    .map((l) => {
      if (l.kind === 'hr') return '<hr>'
      if (l.kind === 'gap') return '<div style="height:8px"></div>'
      if (l.kind === 'row') return `<div class="r${l.bold ? ' b' : ''}"><span>${esc(l.left)}</span><span>${esc(l.right)}</span></div>`
      const cls = [l.center && 'c', l.bold && 'b', l.big && 'h'].filter(Boolean).join(' ')
      return `<div class="${cls}">${esc(l.text)}</div>`
    })
    .join('')
}
