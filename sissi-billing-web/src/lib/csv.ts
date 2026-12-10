// Ekspor tabel ke CSV yang langsung terbuka rapi di Excel (BOM UTF-8, pemisah
// titik koma seperti setelan regional Indonesia).

const cell = (v: unknown) => {
  const s = v == null ? '' : String(v)
  return /[;"\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s
}

export function buildCsv(rows: unknown[][]) {
  return rows.map((r) => r.map(cell).join(';')).join('\r\n')
}

export function downloadCsv(fileName: string, rows: unknown[][]) {
  const blob = new Blob(['﻿', buildCsv(rows)], { type: 'text/csv;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = fileName
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}
